import { relationalStore } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import {
  AuthType,
  BodyType,
  CategoryModel,
  ExecutionHistoryModel,
  HttpMethod,
  KeyValueItem,
  ResponseDisplayMode,
  ShortcutModel,
  TriggerSource,
  VariableModel,
  VariableType,
  WidgetBindingModel
} from '../model/ShortcutModels';

const DOMAIN = 0x0001;
const TAG = 'DatabaseManager';

const STORE_CONFIG: relationalStore.StoreConfig = {
  name: 'http_shortcuts.db',
  securityLevel: relationalStore.SecurityLevel.S2
};

export class DatabaseManager {
  private rdbStore: relationalStore.RdbStore | null = null;
  private initPromise: Promise<void> | null = null;

  async init(context: common.Context): Promise<void> {
    if (this.rdbStore !== null) {
      return;
    }
    if (this.initPromise !== null) {
      return this.initPromise;
    }
    this.initPromise = this.doInit(context);
    try {
      await this.initPromise;
    } finally {
      this.initPromise = null;
    }
  }

  private async doInit(context: common.Context): Promise<void> {
    this.rdbStore = await relationalStore.getRdbStore(context, STORE_CONFIG);
    await this.createTables();
    await this.seedDefaultDataIfEmpty();
    hilog.info(DOMAIN, TAG, 'Database initialized successfully');
  }

  private ensureStore(): relationalStore.RdbStore {
    if (this.rdbStore === null) {
      throw new Error('DatabaseManager not initialized');
    }
    return this.rdbStore;
  }

  private async createTables(): Promise<void> {
    const store = this.ensureStore();
    await store.executeSql(`
      CREATE TABLE IF NOT EXISTS categories (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        icon_symbol TEXT NOT NULL,
        sort_order INTEGER DEFAULT 0
      )
    `);

    await store.executeSql(`
      CREATE TABLE IF NOT EXISTS shortcuts (
        id TEXT PRIMARY KEY,
        category_id TEXT NOT NULL,
        name TEXT NOT NULL,
        description TEXT DEFAULT '',
        method TEXT NOT NULL,
        url TEXT NOT NULL,
        query_params_json TEXT DEFAULT '[]',
        headers_json TEXT DEFAULT '[]',
        body_type TEXT DEFAULT 'none',
        body TEXT DEFAULT '',
        auth_type TEXT DEFAULT 'none',
        auth_username TEXT DEFAULT '',
        auth_password TEXT DEFAULT '',
        auth_token TEXT DEFAULT '',
        timeout_ms INTEGER DEFAULT 15000,
        follow_redirects INTEGER DEFAULT 1,
        response_mode TEXT DEFAULT 'sheet',
        icon_symbol TEXT DEFAULT 'sys.symbol.bolt_fill',
        icon_color TEXT DEFAULT '#0A59F7',
        sort_order INTEGER DEFAULT 0,
        created_at INTEGER DEFAULT 0,
        updated_at INTEGER DEFAULT 0,
        last_status_code INTEGER DEFAULT 0,
        last_executed_at INTEGER DEFAULT 0
      )
    `);

    await store.executeSql(`
      CREATE TABLE IF NOT EXISTS variables (
        id TEXT PRIMARY KEY,
        var_key TEXT NOT NULL UNIQUE,
        title TEXT NOT NULL,
        var_type TEXT NOT NULL,
        var_value TEXT DEFAULT '',
        options_json TEXT DEFAULT '[]',
        remember_value INTEGER DEFAULT 1,
        updated_at INTEGER DEFAULT 0
      )
    `);

    await store.executeSql(`
      CREATE TABLE IF NOT EXISTS execution_history (
        id TEXT PRIMARY KEY,
        shortcut_id TEXT NOT NULL,
        shortcut_name TEXT NOT NULL,
        method TEXT NOT NULL,
        resolved_url TEXT NOT NULL,
        request_headers_json TEXT DEFAULT '{}',
        request_body TEXT DEFAULT '',
        status_code INTEGER DEFAULT 0,
        response_headers_json TEXT DEFAULT '{}',
        response_body TEXT DEFAULT '',
        duration_ms INTEGER DEFAULT 0,
        success INTEGER DEFAULT 0,
        error_message TEXT DEFAULT '',
        trigger_source TEXT DEFAULT 'app',
        executed_at INTEGER DEFAULT 0
      )
    `);

    await store.executeSql(`
      CREATE TABLE IF NOT EXISTS widget_bindings (
        form_id TEXT PRIMARY KEY,
        form_name TEXT NOT NULL,
        dimension TEXT NOT NULL,
        shortcut_ids_json TEXT DEFAULT '[]',
        updated_at INTEGER DEFAULT 0
      )
    `);
  }

  private async seedDefaultDataIfEmpty(): Promise<void> {
    const categories = await this.getCategories();
    if (categories.length > 0) {
      return;
    }

    const now = Date.now();
    await this.upsertCategory({
      id: 'cat_default',
      name: '常用接口',
      iconSymbol: 'sys.symbol.bolt_fill',
      sortOrder: 0
    });
    await this.upsertCategory({
      id: 'cat_smarthome',
      name: '智能家居',
      iconSymbol: 'sys.symbol.house_fill',
      sortOrder: 1
    });

    await this.upsertVariable({
      id: 'var_demo_msg',
      key: 'message',
      title: '推送消息内容',
      type: 'text',
      value: '来自鸿蒙 HTTP 快捷方式',
      options: [],
      rememberValue: true,
      updatedAt: now
    });

    await this.upsertShortcut({
      id: 'sc_demo_ip',
      categoryId: 'cat_default',
      name: '查询出口 IP',
      description: 'GET 请求示例，快速查看当前网络出口 IP',
      method: 'GET',
      url: 'https://httpbin.org/ip',
      queryParams: [],
      headers: [{ key: 'Accept', value: 'application/json', enabled: true }],
      bodyType: 'none',
      body: '',
      authType: 'none',
      authUsername: '',
      authPassword: '',
      authToken: '',
      timeoutMs: 15000,
      followRedirects: true,
      responseMode: 'sheet',
      iconSymbol: 'lucide:globe',
      iconColor: '#2D6CDF',
      sortOrder: 0,
      createdAt: now,
      updatedAt: now,
      lastStatusCode: 0,
      lastExecutedAt: 0
    });

    await this.upsertShortcut({
      id: 'sc_demo_webhook',
      categoryId: 'cat_default',
      name: '发送 Webhook',
      description: '带动态变量 {{message}} 的 POST JSON 示例',
      method: 'POST',
      url: 'https://httpbin.org/post',
      queryParams: [],
      headers: [{ key: 'Content-Type', value: 'application/json', enabled: true }],
      bodyType: 'json',
      body: '{\n  "source": "HarmonyOS",\n  "message": "{{message}}"\n}',
      authType: 'none',
      authUsername: '',
      authPassword: '',
      authToken: '',
      timeoutMs: 15000,
      followRedirects: true,
      responseMode: 'sheet',
      iconSymbol: 'lucide:send',
      iconColor: '#2E9B6F',
      sortOrder: 1,
      createdAt: now,
      updatedAt: now,
      lastStatusCode: 0,
      lastExecutedAt: 0
    });

    await this.upsertShortcut({
      id: 'sc_demo_light',
      categoryId: 'cat_smarthome',
      name: '客厅灯光开关',
      description: '智能家居 Webhook 模板（可绑定到桌面卡片或小艺）',
      method: 'POST',
      url: 'https://httpbin.org/anything/living-room/toggle',
      queryParams: [],
      headers: [{ key: 'Content-Type', value: 'application/json', enabled: true }],
      bodyType: 'json',
      body: '{\n  "entity_id": "light.living_room",\n  "action": "toggle"\n}',
      authType: 'none',
      authUsername: '',
      authPassword: '',
      authToken: '',
      timeoutMs: 10000,
      followRedirects: true,
      responseMode: 'toast',
      iconSymbol: 'lucide:lightbulb',
      iconColor: '#D68A38',
      sortOrder: 0,
      createdAt: now,
      updatedAt: now,
      lastStatusCode: 0,
      lastExecutedAt: 0
    });
  }

  // ==================== Categories ====================

  async getCategories(): Promise<CategoryModel[]> {
    const store = this.ensureStore();
    const predicates = new relationalStore.RdbPredicates('categories');
    predicates.orderByAsc('sort_order');
    const resultSet = await store.query(predicates);
    const list: CategoryModel[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push({
          id: resultSet.getString(resultSet.getColumnIndex('id')),
          name: resultSet.getString(resultSet.getColumnIndex('name')),
          iconSymbol: resultSet.getString(resultSet.getColumnIndex('icon_symbol')),
          sortOrder: resultSet.getLong(resultSet.getColumnIndex('sort_order'))
        });
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  async upsertCategory(category: CategoryModel): Promise<void> {
    const store = this.ensureStore();
    const valueBucket: relationalStore.ValuesBucket = {
      id: category.id,
      name: category.name,
      icon_symbol: category.iconSymbol,
      sort_order: category.sortOrder
    };
    await store.insert('categories', valueBucket, relationalStore.ConflictResolution.ON_CONFLICT_REPLACE);
  }

  async deleteCategory(categoryId: string): Promise<void> {
    const store = this.ensureStore();
    const predicates = new relationalStore.RdbPredicates('categories');
    predicates.equalTo('id', categoryId);
    await store.delete(predicates);
  }

  // ==================== Shortcuts ====================

  async getShortcuts(categoryId?: string): Promise<ShortcutModel[]> {
    const store = this.ensureStore();
    const predicates = new relationalStore.RdbPredicates('shortcuts');
    if (categoryId !== undefined && categoryId.length > 0) {
      predicates.equalTo('category_id', categoryId);
    }
    predicates.orderByAsc('sort_order');
    const resultSet = await store.query(predicates);
    const list: ShortcutModel[] = [];
    try {
      while (resultSet.goToNextRow()) {
        list.push(this.parseShortcutRow(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return list;
  }

  async getShortcutById(id: string): Promise<ShortcutModel | null> {
    const store = this.ensureStore();
    const predicates = new relationalStore.RdbPredicates('shortcuts');
    predicates.equalTo('id', id);
    const resultSet = await store.query(predicates);
    try {
      if (resultSet.goToNextRow()) {
        return this.parseShortcutRow(resultSet);
      }
      return null;
    } finally {
      resultSet.close();
    }
  }

  async findShortcutByName(name: string): Promise<ShortcutModel | null> {
    const store = this.ensureStore();
    const predicates = new relationalStore.RdbPredicates('shortcuts');
    predicates.equalTo('name', name);
    const resultSet = await store.query(predicates);
    try {
      if (resultSet.goToNextRow()) {
        return this.parseShortcutRow(resultSet);
      }
      return null;
    } finally {
      resultSet.close();
    }
  }

  async upsertShortcut(shortcut: ShortcutModel): Promise<void> {
    const store = this.ensureStore();
    const valueBucket: relationalStore.ValuesBucket = {
      id: shortcut.id,
      category_id: shortcut.categoryId,
      name: shortcut.name,
      description: shortcut.description,
      method: shortcut.method,
      url: shortcut.url,
      query_params_json: JSON.stringify(shortcut.queryParams),
      headers_json: JSON.stringify(shortcut.headers),
      body_type: shortcut.bodyType,
      body: shortcut.body,
      auth_type: shortcut.authType,
      auth_username: shortcut.authUsername,
      auth_password: shortcut.authPassword,
      auth_token: shortcut.authToken,
      timeout_ms: shortcut.timeoutMs,
      follow_redirects: shortcut.followRedirects ? 1 : 0,
      response_mode: shortcut.responseMode,
      icon_symbol: shortcut.iconSymbol,
      icon_color: shortcut.iconColor,
      sort_order: shortcut.sortOrder,
      created_at: shortcut.createdAt,
      updated_at: shortcut.updatedAt,
      last_status_code: shortcut.lastStatusCode,
      last_executed_at: shortcut.lastExecutedAt
    };
    await store.insert('shortcuts', valueBucket, relationalStore.ConflictResolution.ON_CONFLICT_REPLACE);
  }

  async updateShortcutLastExecution(shortcutId: string, statusCode: number, executedAt: number): Promise<void> {
    const store = this.ensureStore();
    const predicates = new relationalStore.RdbPredicates('shortcuts');
    predicates.equalTo('id', shortcutId);
    const bucket: relationalStore.ValuesBucket = {
      last_status_code: statusCode,
      last_executed_at: executedAt
    };
    await store.update(bucket, predicates);
  }

  async deleteShortcut(id: string): Promise<void> {
    const store = this.ensureStore();
    const predicates = new relationalStore.RdbPredicates('shortcuts');
    predicates.equalTo('id', id);
    await store.delete(predicates);
  }

  private parseShortcutRow(rs: relationalStore.ResultSet): ShortcutModel {
    return {
      id: rs.getString(rs.getColumnIndex('id')),
      categoryId: rs.getString(rs.getColumnIndex('category_id')),
      name: rs.getString(rs.getColumnIndex('name')),
      description: rs.getString(rs.getColumnIndex('description')),
      method: rs.getString(rs.getColumnIndex('method')) as HttpMethod,
      url: rs.getString(rs.getColumnIndex('url')),
      queryParams: this.safeParseKeyValue(rs.getString(rs.getColumnIndex('query_params_json'))),
      headers: this.safeParseKeyValue(rs.getString(rs.getColumnIndex('headers_json'))),
      bodyType: rs.getString(rs.getColumnIndex('body_type')) as BodyType,
      body: rs.getString(rs.getColumnIndex('body')),
      authType: rs.getString(rs.getColumnIndex('auth_type')) as AuthType,
      authUsername: rs.getString(rs.getColumnIndex('auth_username')),
      authPassword: rs.getString(rs.getColumnIndex('auth_password')),
      authToken: rs.getString(rs.getColumnIndex('auth_token')),
      timeoutMs: rs.getLong(rs.getColumnIndex('timeout_ms')),
      followRedirects: rs.getLong(rs.getColumnIndex('follow_redirects')) === 1,
      responseMode: rs.getString(rs.getColumnIndex('response_mode')) as ResponseDisplayMode,
      iconSymbol: rs.getString(rs.getColumnIndex('icon_symbol')),
      iconColor: rs.getString(rs.getColumnIndex('icon_color')),
      sortOrder: rs.getLong(rs.getColumnIndex('sort_order')),
      createdAt: rs.getLong(rs.getColumnIndex('created_at')),
      updatedAt: rs.getLong(rs.getColumnIndex('updated_at')),
      lastStatusCode: rs.getLong(rs.getColumnIndex('last_status_code')),
      lastExecutedAt: rs.getLong(rs.getColumnIndex('last_executed_at'))
    };
  }

  // ==================== Variables ====================

  async getVariables(): Promise<VariableModel[]> {
    const store = this.ensureStore();
    const predicates = new relationalStore.RdbPredicates('variables');
    predicates.orderByDesc('updated_at');
    const rs = await store.query(predicates);
    const list: VariableModel[] = [];
    try {
      while (rs.goToNextRow()) {
        list.push({
          id: rs.getString(rs.getColumnIndex('id')),
          key: rs.getString(rs.getColumnIndex('var_key')),
          title: rs.getString(rs.getColumnIndex('title')),
          type: rs.getString(rs.getColumnIndex('var_type')) as VariableType,
          value: rs.getString(rs.getColumnIndex('var_value')),
          options: this.safeParseStringArray(rs.getString(rs.getColumnIndex('options_json'))),
          rememberValue: rs.getLong(rs.getColumnIndex('remember_value')) === 1,
          updatedAt: rs.getLong(rs.getColumnIndex('updated_at'))
        });
      }
    } finally {
      rs.close();
    }
    return list;
  }

  async upsertVariable(variable: VariableModel): Promise<void> {
    const store = this.ensureStore();
    const bucket: relationalStore.ValuesBucket = {
      id: variable.id,
      var_key: variable.key,
      title: variable.title,
      var_type: variable.type,
      var_value: variable.value,
      options_json: JSON.stringify(variable.options),
      remember_value: variable.rememberValue ? 1 : 0,
      updated_at: variable.updatedAt
    };
    await store.insert('variables', bucket, relationalStore.ConflictResolution.ON_CONFLICT_REPLACE);
  }

  async deleteVariable(id: string): Promise<void> {
    const store = this.ensureStore();
    const predicates = new relationalStore.RdbPredicates('variables');
    predicates.equalTo('id', id);
    await store.delete(predicates);
  }

  // ==================== Execution History ====================

  async getHistory(limit: number = 100): Promise<ExecutionHistoryModel[]> {
    const store = this.ensureStore();
    const predicates = new relationalStore.RdbPredicates('execution_history');
    predicates.orderByDesc('executed_at');
    predicates.limitAs(limit);
    const rs = await store.query(predicates);
    const list: ExecutionHistoryModel[] = [];
    try {
      while (rs.goToNextRow()) {
        list.push({
          id: rs.getString(rs.getColumnIndex('id')),
          shortcutId: rs.getString(rs.getColumnIndex('shortcut_id')),
          shortcutName: rs.getString(rs.getColumnIndex('shortcut_name')),
          method: rs.getString(rs.getColumnIndex('method')) as HttpMethod,
          resolvedUrl: rs.getString(rs.getColumnIndex('resolved_url')),
          requestHeadersJson: rs.getString(rs.getColumnIndex('request_headers_json')),
          requestBody: rs.getString(rs.getColumnIndex('request_body')),
          statusCode: rs.getLong(rs.getColumnIndex('status_code')),
          responseHeadersJson: rs.getString(rs.getColumnIndex('response_headers_json')),
          responseBody: rs.getString(rs.getColumnIndex('response_body')),
          durationMs: rs.getLong(rs.getColumnIndex('duration_ms')),
          success: rs.getLong(rs.getColumnIndex('success')) === 1,
          errorMessage: rs.getString(rs.getColumnIndex('error_message')),
          triggerSource: rs.getString(rs.getColumnIndex('trigger_source')) as TriggerSource,
          executedAt: rs.getLong(rs.getColumnIndex('executed_at'))
        });
      }
    } finally {
      rs.close();
    }
    return list;
  }

  async insertHistory(entry: ExecutionHistoryModel): Promise<void> {
    const store = this.ensureStore();
    const bucket: relationalStore.ValuesBucket = {
      id: entry.id,
      shortcut_id: entry.shortcutId,
      shortcut_name: entry.shortcutName,
      method: entry.method,
      resolved_url: entry.resolvedUrl,
      request_headers_json: entry.requestHeadersJson,
      request_body: entry.requestBody,
      status_code: entry.statusCode,
      response_headers_json: entry.responseHeadersJson,
      response_body: entry.responseBody,
      duration_ms: entry.durationMs,
      success: entry.success ? 1 : 0,
      error_message: entry.errorMessage,
      trigger_source: entry.triggerSource,
      executed_at: entry.executedAt
    };
    await store.insert('execution_history', bucket, relationalStore.ConflictResolution.ON_CONFLICT_REPLACE);
  }

  async clearHistory(): Promise<void> {
    const store = this.ensureStore();
    const predicates = new relationalStore.RdbPredicates('execution_history');
    await store.delete(predicates);
  }

  // ==================== Widget Bindings ====================

  async getWidgetBindings(): Promise<WidgetBindingModel[]> {
    const store = this.ensureStore();
    const predicates = new relationalStore.RdbPredicates('widget_bindings');
    predicates.orderByDesc('updated_at');
    const rs = await store.query(predicates);
    const list: WidgetBindingModel[] = [];
    try {
      while (rs.goToNextRow()) {
        list.push({
          formId: rs.getString(rs.getColumnIndex('form_id')),
          formName: rs.getString(rs.getColumnIndex('form_name')),
          dimension: rs.getString(rs.getColumnIndex('dimension')),
          shortcutIds: this.safeParseStringArray(rs.getString(rs.getColumnIndex('shortcut_ids_json'))),
          updatedAt: rs.getLong(rs.getColumnIndex('updated_at'))
        });
      }
    } finally {
      rs.close();
    }
    return list;
  }

  async getWidgetBinding(formId: string): Promise<WidgetBindingModel | null> {
    const store = this.ensureStore();
    const predicates = new relationalStore.RdbPredicates('widget_bindings');
    predicates.equalTo('form_id', formId);
    const rs = await store.query(predicates);
    try {
      if (rs.goToNextRow()) {
        return {
          formId: rs.getString(rs.getColumnIndex('form_id')),
          formName: rs.getString(rs.getColumnIndex('form_name')),
          dimension: rs.getString(rs.getColumnIndex('dimension')),
          shortcutIds: this.safeParseStringArray(rs.getString(rs.getColumnIndex('shortcut_ids_json'))),
          updatedAt: rs.getLong(rs.getColumnIndex('updated_at'))
        };
      }
      return null;
    } finally {
      rs.close();
    }
  }

  async upsertWidgetBinding(binding: WidgetBindingModel): Promise<void> {
    const store = this.ensureStore();
    const bucket: relationalStore.ValuesBucket = {
      form_id: binding.formId,
      form_name: binding.formName,
      dimension: binding.dimension,
      shortcut_ids_json: JSON.stringify(binding.shortcutIds),
      updated_at: binding.updatedAt
    };
    await store.insert('widget_bindings', bucket, relationalStore.ConflictResolution.ON_CONFLICT_REPLACE);
  }

  async deleteWidgetBinding(formId: string): Promise<void> {
    const store = this.ensureStore();
    const predicates = new relationalStore.RdbPredicates('widget_bindings');
    predicates.equalTo('form_id', formId);
    await store.delete(predicates);
  }

  // ==================== Helpers ====================

  private safeParseKeyValue(raw: string): KeyValueItem[] {
    try {
      const parsed = JSON.parse(raw) as KeyValueItem[];
      return Array.isArray(parsed) ? parsed : [];
    } catch {
      return [];
    }
  }

  private safeParseStringArray(raw: string): string[] {
    try {
      const parsed = JSON.parse(raw) as string[];
      return Array.isArray(parsed) ? parsed : [];
    } catch {
      return [];
    }
  }
}
