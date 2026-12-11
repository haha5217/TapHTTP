import { promptAction } from '@kit.ArkUI';
import { pasteboard } from '@kit.BasicServicesKit';
import { vibrator } from '@kit.SensorServiceKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import {
  CategoryModel,
  ExecutionHistoryModel,
  ShortcutExecutionResult,
  ShortcutModel,
  TriggerSource,
  VariableModel,
  WidgetBindingModel,
  generateId
} from '../data/model/ShortcutModels';
import { AppRepository } from '../data/repository/AppRepository';
import { HttpExecutor } from '../core/network/HttpExecutor';
import { VariableResolver } from '../core/variable/VariableResolver';
import { CurlConverter } from '../core/network/CurlConverter';
import { BackupManager } from '../core/migration/BackupManager';
import { WidgetUpdater } from '../widget/WidgetUpdater';

const DOMAIN = 0x0003;
const TAG = 'AppStore';

@ObservedV2
export class AppStore {
  private static instance: AppStore | null = null;

  @Trace categories: CategoryModel[] = [];
  @Trace shortcuts: ShortcutModel[] = [];
  @Trace variables: VariableModel[] = [];
  @Trace history: ExecutionHistoryModel[] = [];
  @Trace widgetBindings: WidgetBindingModel[] = [];

  @Trace selectedCategoryId: string = 'ALL';
  @Trace searchText: string = '';
  @Trace isGridLayout: boolean = true;
  @Trace runningShortcutId: string = '';
  @Trace activeTabIndex: number = 0;

  @Trace showEditorSheet: boolean = false;
  @Trace editingShortcut: ShortcutModel | null = null;

  @Trace showResponseSheet: boolean = false;
  @Trace activeResponse: ShortcutExecutionResult | null = null;

  @Trace showCurlImportSheet: boolean = false;
  @Trace sharedIncomingText: string = '';
  @Trace sheetRevision: number = 0;
  @Trace pendingWidgetFormId: string = '';
  @Trace widgetConfigRevision: number = 0;

  static getInstance(): AppStore {
    if (AppStore.instance === null) {
      AppStore.instance = new AppStore();
    }
    return AppStore.instance;
  }

  async refreshAll(): Promise<void> {
    const repo = AppRepository.getInstance();
    this.categories = await repo.getCategories();
    this.shortcuts = await repo.getShortcuts();
    this.variables = await repo.getVariables();
    this.history = await repo.getHistory(100);
    this.widgetBindings = await repo.getWidgetBindings();
  }

  getFilteredShortcuts(): ShortcutModel[] {
    const query = this.searchText.trim().toLowerCase();
    return this.shortcuts.filter((sc: ShortcutModel): boolean => {
      const catMatch = this.selectedCategoryId === 'ALL' || sc.categoryId === this.selectedCategoryId;
      if (!catMatch) {
        return false;
      }
      if (query.length === 0) {
        return true;
      }
      return sc.name.toLowerCase().includes(query) ||
        sc.url.toLowerCase().includes(query) ||
        sc.description.toLowerCase().includes(query) ||
        sc.method.toLowerCase().includes(query);
    });
  }

  async saveShortcut(shortcut: ShortcutModel): Promise<void> {
    const repo = AppRepository.getInstance();
    await repo.saveShortcut(shortcut);
    await this.refreshAll();
    await WidgetUpdater.refreshAllWidgets();
  }

  async deleteShortcut(id: string): Promise<void> {
    const repo = AppRepository.getInstance();
    await repo.deleteShortcut(id);
    await this.refreshAll();
    await WidgetUpdater.refreshAllWidgets();
  }

  async addCategory(name: string): Promise<void> {
    const trimmed = name.trim();
    if (trimmed.length === 0) {
      return;
    }
    const repo = AppRepository.getInstance();
    await repo.saveCategory({
      id: generateId('cat'),
      name: trimmed,
      iconSymbol: 'sys.symbol.folder_fill',
      sortOrder: this.categories.length
    });
    await this.refreshAll();
  }

  async renameCategory(categoryId: string, newName: string): Promise<void> {
    const trimmed = newName.trim();
    if (trimmed.length === 0) {
      return;
    }
    const existing = this.categories.find((c: CategoryModel) => c.id === categoryId);
    if (existing === undefined) {
      return;
    }
    const repo = AppRepository.getInstance();
    await repo.saveCategory({
      id: existing.id,
      name: trimmed,
      iconSymbol: existing.iconSymbol,
      sortOrder: existing.sortOrder
    });
    await this.refreshAll();
  }

  async deleteCategory(categoryId: string): Promise<void> {
    const repo = AppRepository.getInstance();
    // 将该分组下的快捷方式转为不分组，避免丢失
    for (const sc of this.shortcuts) {
      if (sc.categoryId === categoryId) {
        sc.categoryId = '';
        await repo.saveShortcut(sc);
      }
    }
    await repo.deleteCategory(categoryId);
    if (this.selectedCategoryId === categoryId) {
      this.selectedCategoryId = 'ALL';
    }
    await this.refreshAll();
  }

  async saveVariable(variable: VariableModel): Promise<void> {
    const repo = AppRepository.getInstance();
    await repo.saveVariable(variable);
    await this.refreshAll();
  }

  async deleteVariable(id: string): Promise<void> {
    const repo = AppRepository.getInstance();
    await repo.deleteVariable(id);
    await this.refreshAll();
  }

  async clearHistory(): Promise<void> {
    const repo = AppRepository.getInstance();
    await repo.clearHistory();
    await this.refreshAll();
  }

  async updateWidgetBinding(binding: WidgetBindingModel): Promise<void> {
    const repo = AppRepository.getInstance();
    await repo.saveWidgetBinding(binding);
    await this.refreshAll();
    await WidgetUpdater.refreshWidgetById(binding.formId);
  }

  async triggerShortcut(
    shortcut: ShortcutModel,
    source: TriggerSource = 'app',
    presetValues?: Record<string, string>
  ): Promise<void> {
    this.triggerHaptic();
    await this.executeResolvedShortcut(shortcut, source, presetValues);
  }

  async executeResolvedShortcut(
    shortcut: ShortcutModel,
    source: TriggerSource,
    runtimeOverrides?: Record<string, string>
  ): Promise<ShortcutExecutionResult> {
    this.runningShortcutId = shortcut.id;
    try {
      const result = await HttpExecutor.execute(shortcut, this.variables, source, runtimeOverrides);
      await this.refreshAll();
      await WidgetUpdater.refreshWidgetsForShortcut(shortcut.id, result);

      if (shortcut.responseMode === 'toast') {
        const msg = result.success
          ? `${shortcut.name} 成功 (${result.statusCode}, ${result.durationMs}ms)`
          : `${shortcut.name} 失败: ${result.errorMessage}`;
        this.showToast(msg);
      } else if (shortcut.responseMode === 'sheet' || shortcut.responseMode === 'fullscreen') {
        this.activeResponse = result;
        this.showResponseSheet = true;
        this.sheetRevision++;
      }
      return result;
    } finally {
      this.runningShortcutId = '';
    }
  }

  importFromCurl(curlText: string): ShortcutModel {
    const targetCategory = this.selectedCategoryId !== 'ALL'
      ? this.selectedCategoryId
      : (this.categories.length > 0 ? this.categories[0].id : 'cat_default');
    return CurlConverter.parseCurl(curlText, targetCategory);
  }

  exportBackupJson(): string {
    return BackupManager.exportToJson(this.categories, this.shortcuts, this.variables);
  }

  async importBackupJson(rawJson: string): Promise<string> {
    const parsed = BackupManager.parseImportJson(rawJson);
    const repo = AppRepository.getInstance();
    for (const cat of parsed.categories) {
      await repo.saveCategory(cat);
    }
    for (const v of parsed.variables) {
      await repo.saveVariable(v);
    }
    for (const sc of parsed.shortcuts) {
      await repo.saveShortcut(sc);
    }
    await this.refreshAll();
    await WidgetUpdater.refreshAllWidgets();
    const label = parsed.sourceFormat === 'android_http_shortcuts' ? 'Android 原版配置' : '鸿蒙备份';
    return `已导入${label}：${parsed.shortcuts.length} 个快捷方式，${parsed.variables.length} 个变量`;
  }

  copyText(text: string, toastMessage: string = '已复制到剪贴板'): void {
    try {
      const pasteData = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, text);
      const systemPasteboard = pasteboard.getSystemPasteboard();
      systemPasteboard.setDataSync(pasteData);
      this.showToast(toastMessage);
    } catch (e) {
      hilog.error(DOMAIN, TAG, 'Copy to clipboard failed');
    }
  }

  showToast(message: string): void {
    try {
      promptAction.showToast({ message, duration: 2200 });
    } catch {
      // Ignore in background context
    }
  }

  triggerHaptic(): void {
    try {
      vibrator.startVibration(
        { type: 'preset', effectId: 'haptic.effect.soft', count: 1 },
        { id: 0, usage: 'touch' }
      );
    } catch {
      // Optional haptic
    }
  }
}
