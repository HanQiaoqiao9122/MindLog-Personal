import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:mindlog/data/repositories/diary_repository.dart';
import 'package:mindlog/data/repositories/diary_local_data_source.dart';
import 'package:mindlog/data/repositories/diary_remote_data_source.dart';
import 'package:mindlog/data/model/diary_entry.dart';
import 'package:mindlog/data/model/diary_schema.dart';

// -------------------
// Mocks
// -------------------
class MockLocal extends Mock implements IDiaryLocalDataSource {}
class MockRemote extends Mock implements IDiaryRemoteDataSource {}

class FakeDiaryEntry extends Fake implements DiaryEntry {}

void main() {
  setUpAll(() {
    registerFallbackValue(FakeDiaryEntry());
  });

  late MockLocal local;
  late MockRemote remote;
  late DiaryRepository repo;

  DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  DiaryEntry makeRemoteEntry(DateTime day) {
    return DiaryEntry(
      id: 'remote_id',
      userId: 'u1',
      entryDate: day,
      origin: 'cloud',
      status: DiarySchema.statusRawDraft,
      content: 'hello',
      emoji: 'happy',
      tags: const ['t1'],
      structuredData: const {'a': 1},
      aiCount: 0,
      createdAt: DateTime(2026, 3, 5, 10),
      updatedAt: DateTime(2026, 3, 5, 10, 1),
    );
  }

  setUp(() {
    local = MockLocal();
    remote = MockRemote();
    repo = DiaryRepository(local: local, remote: remote);

    // repo._getExistingEntryByDate 会查 local.getEntries()/getPendingEntries
    when(() => local.getEntries()).thenAnswer((_) async => <DiaryEntry>[]);
    when(() => local.getPendingEntries()).thenAnswer((_) async => <DiaryEntry>[]);

    // saveEntry 允许被调用
    when(() => local.saveEntry(any(), isPending: any(named: 'isPending')))
        .thenAnswer((_) async {});
  });

  test('createDiary: remote success -> returns remote entry and notifier contains remote entry', () async {
    final now = DateTime(2026, 3, 5, 23, 59, 59);
    final day = dateOnly(now);

    final remoteEntry = makeRemoteEntry(day);

    when(() => remote.saveOfflineDraft(
      entryDate: day,
      content: 'hello',
      emoji: 'happy',
      tags: const ['t1'],
      structuredData: const {'a': 1},
    )).thenAnswer((_) async => remoteEntry);

    final input = DiaryCreateInput(
      entryDate: now, // repo 会做 dateOnly
      content: 'hello',
      emoji: 'happy',
      tags: const ['t1'],
      structuredData: const {'a': 1},
      images: null,
    );

    final result = await repo.createDiary(input);

    // 返回值应该是 remoteEntry
    expect(result.id, 'remote_id');
    expect(dateOnly(result.entryDate), day);
    expect(result.origin, 'cloud');

    // notifier 最终应该是 remoteEntry（remote 成功会 _upsertNotifier(remoteEntry)）
    expect(repo.entriesNotifier.value, isNotEmpty);
    expect(repo.entriesNotifier.value.first.id, 'remote_id');

    // remote RPC 调用一次
    verify(() => remote.saveOfflineDraft(
      entryDate: day,
      content: 'hello',
      emoji: 'happy',
      tags: const ['t1'],
      structuredData: const {'a': 1},
    )).called(1);

    // local.saveEntry 至少会被调用一次（本地 draft + remote 覆盖）
    verify(() => local.saveEntry(any(), isPending: any(named: 'isPending')))
        .called(greaterThanOrEqualTo(1));
  });

  test('createDiary: remote throws -> returns local draft and notifier contains local draft', () async {
    final now = DateTime(2026, 3, 5, 10, 10);
    final day = dateOnly(now);

    when(() => remote.saveOfflineDraft(
      entryDate: day,
      content: 'offline',
      emoji: 'sad',
      tags: null,
      structuredData: null,
    )).thenThrow(Exception('network down'));

    final input = DiaryCreateInput(
      entryDate: now,
      content: 'offline',
      emoji: 'sad',
      images: null,
    );

    final result = await repo.createDiary(input);

    // remote 失败 => saveOfflineDraft 返回 localDraft
    expect(result.id.startsWith('local_'), true);
    expect(dateOnly(result.entryDate), day);
    expect(result.origin, 'offline');
    expect(result.status, DiarySchema.statusRawDraft);

    // notifier 最终是 localDraft
    expect(repo.entriesNotifier.value, isNotEmpty);
    expect(repo.entriesNotifier.value.first.id, result.id);

    verify(() => remote.saveOfflineDraft(
      entryDate: day,
      content: 'offline',
      emoji: 'sad',
      tags: null,
      structuredData: null,
    )).called(1);
  });

  test('createDiary: images provided -> clear pending and enqueue max 3 using bestLocalPath', () async {
    final now = DateTime(2026, 3, 5, 12, 0);
    final day = dateOnly(now);

    // remote 成功，让 createDiary 顺利完成
    when(() => remote.saveOfflineDraft(
      entryDate: day,
      content: 'c',
      emoji: 'happy',
      tags: null,
      structuredData: null,
    )).thenAnswer((_) async => makeRemoteEntry(day).copyWith(content: 'c'));

    // images 相关 local 方法
    when(() => local.deletePendingImagesByDate(any())).thenAnswer((_) async {});
    when(() => local.enqueuePendingImage(
      entryDate: any(named: 'entryDate'),
      cameraPath: any(named: 'cameraPath'),
      localPath: any(named: 'localPath'),
      remotePath: any(named: 'remotePath'),
    )).thenAnswer((_) async {});

    final input = DiaryCreateInput(
      entryDate: now,
      content: 'c',
      emoji: 'happy',
      images: const [
        DiaryImageInput(localPath: '/a.png'),
        DiaryImageInput(cameraPath: '/b.png'), // bestLocalPath -> cameraPath
        DiaryImageInput(localPath: '/c.png'),
        DiaryImageInput(localPath: '/d.png'), // 第4张会被截断
      ],
    );

    await repo.createDiary(input);

    // 先清空当日 pending
    verify(() => local.deletePendingImagesByDate(day)).called(1);

    // enqueue 只会发生 3 次
    verify(() => local.enqueuePendingImage(
      entryDate: day,
      cameraPath: null,
      localPath: '/a.png',
      remotePath: null,
    )).called(1);

    verify(() => local.enqueuePendingImage(
      entryDate: day,
      cameraPath: null, // repo 里 addDiaryImageByDate 只传 localFilePath，所以 cameraPath 这里会是 null
      localPath: '/b.png',
      remotePath: null,
    )).called(1);

    verify(() => local.enqueuePendingImage(
      entryDate: day,
      cameraPath: null,
      localPath: '/c.png',
      remotePath: null,
    )).called(1);

    // 第4张不应 enqueue
    verifyNever(() => local.enqueuePendingImage(
      entryDate: day,
      cameraPath: any(named: 'cameraPath'),
      localPath: '/d.png',
      remotePath: any(named: 'remotePath'),
    ));
  });
}