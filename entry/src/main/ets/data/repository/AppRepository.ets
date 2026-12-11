import { common } from '@kit.AbilityKit';
import { DatabaseManager } from './DatabaseManager';
import {
  CategoryModel,
  ExecutionHistoryModel,
  ShortcutModel,
  VariableModel,
  WidgetBindingModel
} from '../model/ShortcutModels';

export class AppRepository {
  private static instance: AppRepository | null = null;
  private readonly db: DatabaseManager = new DatabaseManager();
  private savedContext: common.Context | null = null;

  static getInstance(): AppRepository {
    if (AppRepository.instance === null) {
      AppRepository.instance = new AppRepository();
    }
    return AppRepository.instance;
  }

  async init(context?: common.Context): Promise<void> {
    if (context !== undefined) {
      this.savedContext = context;
    }
    if (this.savedContext !== null) {
      await this.db.init(this.savedContext);
    }
  }

  async getCategories(): Promise<CategoryModel[]> {
    return this.db.getCategories();
  }

  async saveCategory(category: CategoryModel): Promise<void> {
    await this.db.upsertCategory(category);
  }

  async deleteCategory(categoryId: string): Promise<void> {
    await this.db.deleteCategory(categoryId);
  }

  async getShortcuts(categoryId?: string): Promise<ShortcutModel[]> {
    return this.db.getShortcuts(categoryId);
  }

  async getShortcutById(id: string): Promise<ShortcutModel | null> {
    return this.db.getShortcutById(id);
  }

  async findShortcutByName(name: string): Promise<ShortcutModel | null> {
    return this.db.findShortcutByName(name);
  }

  async saveShortcut(shortcut: ShortcutModel): Promise<void> {
    shortcut.updatedAt = Date.now();
    await this.db.upsertShortcut(shortcut);
  }

  async updateShortcutLastExecution(shortcutId: string, statusCode: number, executedAt: number): Promise<void> {
    await this.db.updateShortcutLastExecution(shortcutId, statusCode, executedAt);
  }

  async deleteShortcut(id: string): Promise<void> {
    await this.db.deleteShortcut(id);
  }

  async getVariables(): Promise<VariableModel[]> {
    return this.db.getVariables();
  }

  async saveVariable(variable: VariableModel): Promise<void> {
    variable.updatedAt = Date.now();
    await this.db.upsertVariable(variable);
  }

  async deleteVariable(id: string): Promise<void> {
    await this.db.deleteVariable(id);
  }

  async getHistory(limit: number = 100): Promise<ExecutionHistoryModel[]> {
    return this.db.getHistory(limit);
  }

  async addHistory(entry: ExecutionHistoryModel): Promise<void> {
    await this.db.insertHistory(entry);
  }

  async clearHistory(): Promise<void> {
    await this.db.clearHistory();
  }

  async getWidgetBindings(): Promise<WidgetBindingModel[]> {
    return this.db.getWidgetBindings();
  }

  async getWidgetBinding(formId: string): Promise<WidgetBindingModel | null> {
    return this.db.getWidgetBinding(formId);
  }

  async saveWidgetBinding(binding: WidgetBindingModel): Promise<void> {
    binding.updatedAt = Date.now();
    await this.db.upsertWidgetBinding(binding);
  }

  async deleteWidgetBinding(formId: string): Promise<void> {
    await this.db.deleteWidgetBinding(formId);
  }
}
