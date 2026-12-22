import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_pm/data/builtin_templates.dart';
import 'package:folio_pm/main.dart';
import 'package:folio_pm/models/industry_template.dart';
import 'package:folio_pm/models/project.dart';
import 'package:folio_pm/services/archive_service.dart';
import 'package:folio_pm/services/project_file_service.dart';
import 'package:folio_pm/services/workspace_storage_service.dart';
import 'package:folio_pm/state/app_state.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory tempRoot;
  late Directory configDir;
  late Directory workspaceDir;
  late WorkspaceStorageService storage;
  late AppState appState;

  setUp(() async {
    tempRoot = await Directory.systemTemp.createTemp('folio_pm_test_');
    configDir = Directory(p.join(tempRoot.path, 'config'));
    workspaceDir = Directory(p.join(tempRoot.path, 'workspace'));
    storage = WorkspaceStorageService(
      overrideConfigDir: configDir.path,
      overrideDefaultWorkspace: workspaceDir.path,
    );
    appState = AppState(storage: storage);
    await appState.initialize();
  });

  tearDown(() async {
    appState.dispose();
    if (tempRoot.existsSync()) {
      await tempRoot.delete(recursive: true);
    }
  });

  group('Built-in Industry Templates', () {
    test('covers all 14 requested industries with valid structure', () {
      const expectedIds = {
        'engineering',
        'research',
        'finance',
        'hr',
        'editorial',
        'medical',
        'archives',
        'legal',
        'novel',
        'comic',
        'art',
        'animation',
        'game',
        'general',
      };
      final actualIds = BuiltInTemplates.all.map((t) => t.id).toSet();
      expect(actualIds, containsAll(expectedIds));

      for (final tpl in BuiltInTemplates.all) {
        expect(tpl.name, isNotEmpty);
        expect(tpl.defaultFolders, isNotEmpty);
        expect(tpl.fields, isNotEmpty);
        expect(tpl.defaultMilestones, isNotEmpty);
        expect(tpl.archiveChecklist, isNotEmpty);
      }
    });

    test('persists and reloads custom industry templates in workspace', () async {
      const custom = IndustryTemplate(
        id: '',
        name: '建筑室内设计',
        category: '设计',
        shortCode: 'INT',
        description: '室内软装与施工图管理',
        iconKey: 'architecture',
        accentColorValue: 0xFF3B82F6,
        defaultFolders: ['01_量房', '02_效果图', '03_施工图'],
        fields: [IndustryFieldDef(key: 'area', label: '套内面积')],
        defaultMilestones: [MilestoneTemplate(title: '平面方案确认', offsetDays: 7)],
        archiveChecklist: ['效果图定稿归档'],
        isBuiltIn: false,
      );

      await appState.saveCustomTemplate(custom);
      expect(appState.customTemplates.length, 1);

      final reloadedState = AppState(storage: storage);
      await reloadedState.initialize();
      expect(reloadedState.customTemplates.length, 1);
      expect(reloadedState.customTemplates.first.name, '建筑室内设计');
      reloadedState.dispose();
    });
  });

  group('Project Storage, Binding & File Management', () {
    test('creates managed project with standard folders and discovers on rescan',
        () async {
      final gameTemplate = BuiltInTemplates.byId('game', const []);
      final created = await appState.createProject(
        name: '代号星港',
        template: gameTemplate,
        storageMode: StorageMode.managed,
        summary: '独立科幻 RPG 游戏项目',
      );

      expect(Directory(created.rootPath).existsSync(), isTrue);
      for (final folder in gameTemplate.defaultFolders) {
        expect(
          Directory(p.join(created.rootPath, folder)).existsSync(),
          isTrue,
        );
      }
      expect(
        storage.projectManifestFile(created.rootPath).existsSync(),
        isTrue,
      );

      // Re-discover from fresh AppState (simulating synced workspace on another device)
      final secondDevice = AppState(storage: storage);
      await secondDevice.initialize();
      expect(secondDevice.projects.length, 1);
      expect(secondDevice.projects.first.name, '代号星港');
      expect(secondDevice.projects.first.milestones.length,
          gameTemplate.defaultMilestones.length);
      secondDevice.dispose();
    });

    test('binds existing directory without moving existing files', () async {
      final existingDir = Directory(p.join(tempRoot.path, 'existing_cad'));
      await existingDir.create(recursive: true);
      final existingFile = File(p.join(existingDir.path, 'bridge_v1.dwg'));
      await existingFile.writeAsString('CAD_BINARY_DATA');

      final engTemplate = BuiltInTemplates.byId('engineering', const []);
      final bound = await appState.createProject(
        name: '跨江大桥设计',
        template: engTemplate,
        storageMode: StorageMode.bound,
        existingFolderPath: existingDir.path,
        scaffoldMissingFolders: true,
      );

      expect(bound.storageMode, StorageMode.bound);
      expect(bound.rootPath, existingDir.path);
      expect(existingFile.existsSync(), isTrue);
      expect(
        Directory(p.join(existingDir.path, '03_施工图与CAD')).existsSync(),
        isTrue,
      );
    });

    test('imports, renames, moves, tags, and searches project files', () async {
      final animTemplate = BuiltInTemplates.byId('animation', const []);
      final project = await appState.createProject(
        name: '夏夜短片',
        template: animTemplate,
        storageMode: StorageMode.managed,
      );

      // External file import + deduplication
      final externalSrc = File(p.join(tempRoot.path, 'storyboard_01.txt'));
      await externalSrc.writeAsString('镜头 01：远景推近');

      final firstImport = await ProjectFileService.importFiles(
        projectRoot: project.rootPath,
        relativeTargetDir: '03_分镜(Storyboard)与动态分镜',
        sourceFilePaths: [externalSrc.path],
      );
      final secondImport = await ProjectFileService.importFiles(
        projectRoot: project.rootPath,
        relativeTargetDir: '03_分镜(Storyboard)与动态分镜',
        sourceFilePaths: [externalSrc.path],
      );

      expect(firstImport.first, endsWith('storyboard_01.txt'));
      expect(secondImport.first, endsWith('storyboard_01_2.txt'));

      // Attach version & tags
      await appState.upsertFileMetadata(
        project,
        FileMetadata(
          relativePath: firstImport.first,
          version: 'v1.2',
          tags: const ['核心交付', '定稿'],
          note: '导演已确认',
          pinned: true,
        ),
      );

      final updated = appState.projectById(project.id)!;
      final foundByTag = await ProjectFileService.searchFiles(
        updated,
        tagFilter: '定稿',
        pinnedOnly: true,
      );
      expect(foundByTag.length, 1);
      expect(foundByTag.first.name, 'storyboard_01.txt');

      // Rename file and sync metadata
      final renamedRel = await ProjectFileService.renameEntry(
        projectRoot: updated.rootPath,
        entry: foundByTag.first,
        newName: 'ep01_storyboard_final.txt',
      );
      await appState.syncFileMetadataAfterRename(
        updated,
        firstImport.first,
        renamedRel,
      );

      final afterRename = appState.projectById(project.id)!;
      expect(afterRename.fileMetadata.containsKey(firstImport.first), isFalse);
      expect(afterRename.fileMetadata[renamedRel]?.version, 'v1.2');
    });
  });

  group('Project Archiving & ZIP Export', () {
    test('seals project with SHA-256 manifest, moves to _归档库, exports ZIP, and unarchives',
        () async {
      final legalTemplate = BuiltInTemplates.byId('legal', const []);
      final project = await appState.createProject(
        name: '知识产权侵权案',
        template: legalTemplate,
        storageMode: StorageMode.managed,
      );

      await ProjectFileService.createMarkdownNote(
        projectRoot: project.rootPath,
        relativeParentDir: '03_证据目录与原件',
        fileName: '证据清单',
        initialContent: '# 证据目录\n1. 著作权登记证书',
      );

      final sealResult = await appState.sealAndArchiveProject(
        project,
        summaryNote: '二审调解结案，全部电子证据与文书核验无误。',
      );

      final sealed = sealResult.updatedProject;
      expect(sealed.isArchived, isTrue);
      expect(sealed.isReadOnly, isTrue);
      expect(sealed.archiveInfo.archiveCode, startsWith('ARC-'));
      expect(sealResult.fileCount, 1);
      expect(
        sealed.rootPath,
        contains(WorkspaceStorageService.archiveRootFolderName),
      );

      final manifestMd = File(sealResult.manifestMarkdownPath);
      expect(manifestMd.existsSync(), isTrue);
      final manifestText = await manifestMd.readAsString();
      expect(manifestText, contains('SHA-256'));
      expect(manifestText, contains('证据清单.md'));
      expect(manifestText, contains('二审调解结案'));

      // Export portable ZIP
      final zipOutPath = p.join(tempRoot.path, 'case_archive.zip');
      await appState.exportProjectZip(sealed, zipOutPath);
      final zipFile = File(zipOutPath);
      expect(zipFile.existsSync(), isTrue);

      final decoded = ZipDecoder().decodeBytes(await zipFile.readAsBytes());
      final archivedNames = decoded.files.map((f) => f.name).toList();
      expect(
        archivedNames.any((n) => n.endsWith(ArchiveService.manifestMdName)),
        isTrue,
      );
      expect(
        archivedNames.any((n) => n.endsWith('证据清单.md')),
        isTrue,
      );

      // Unarchive restores editable active state
      await appState.unarchiveProject(sealed);
      final restored = appState.projectById(sealed.id)!;
      expect(restored.isArchived, isFalse);
      expect(restored.isReadOnly, isFalse);
    });
  });

  group('UI Widget Smoke Test', () {
    testWidgets(
        'renders minimalist desktop shell, navigates tabs, and displays projects',
        (tester) async {
      await tester.runAsync(() async {
        await appState.createProject(
          name: '《群星回响》长篇小说',
          template: BuiltInTemplates.byId('novel', const []),
          storageMode: StorageMode.managed,
          summary: '硬科幻三部曲第一部',
        );
      });

      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(FolioApp(overrideState: appState));
      await tester.pumpAndSettle();

      // Dashboard shows brand, project, and sidebar navigation
      expect(find.text('序库 Folio'), findsOneWidget);
      expect(find.text('工作台总览'), findsOneWidget);
      expect(find.text('《群星回响》长篇小说'), findsOneWidget);

      // Navigate to Industry Templates gallery
      await tester.tap(find.text('行业模板'));
      await tester.pumpAndSettle();
      expect(find.text('行业模板库'), findsOneWidget);
      expect(find.text('工程设计'), findsOneWidget);
      expect(find.text('游戏项目'), findsOneWidget);

      // Navigate to All Projects and open project detail
      await tester.tap(find.text('全部项目'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('《群星回响》长篇小说'));
      await tester.pump();
      // Drain real dart:io directory listing futures across FakeAsync boundary
      for (var i = 0; i < 10; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)),
        );
        await tester.pump();
        if (find.byType(CircularProgressIndicator).evaluate().isEmpty) break;
      }
      await tester.pumpAndSettle();

      // Verify all 4 project tabs appear and standard novel directory is listed
      final tabBar = find.byType(TabBar);
      expect(find.descendant(of: tabBar, matching: find.text('文件中心')),
          findsOneWidget);
      expect(find.descendant(of: tabBar, matching: find.text('整体规划')),
          findsOneWidget);
      expect(find.descendant(of: tabBar, matching: find.text('时间节点')),
          findsOneWidget);
      expect(find.descendant(of: tabBar, matching: find.text('结项归档')),
          findsOneWidget);
      expect(find.text('01_世界观与总大纲'), findsAtLeastNWidgets(1));

      // Switch across Plan, Timeline, and Archive tabs to ensure clean rendering
      await tester.tap(find.descendant(of: tabBar, matching: find.text('整体规划')));
      await tester.pumpAndSettle();
      expect(find.text('整体规划与核心目标'), findsOneWidget);

      await tester.tap(find.descendant(of: tabBar, matching: find.text('时间节点')));
      await tester.pumpAndSettle();
      expect(find.text('项目时间轴与里程碑规划'), findsOneWidget);

      await tester.tap(find.descendant(of: tabBar, matching: find.text('结项归档')));
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();
      expect(find.text('结项归档核对清单'), findsOneWidget);
    });

    testWidgets('adapts cleanly to Android mobile viewport without overflow',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(FolioApp(overrideState: appState));
      await tester.pumpAndSettle();

      expect(find.text('序库 Folio'), findsOneWidget);
      expect(find.text('总览'), findsOneWidget);
      expect(find.text('项目'), findsOneWidget);
      expect(find.text('时间'), findsOneWidget);
      expect(find.text('归档'), findsOneWidget);
    });
  });
}
