import {
  CategoryModel,
  HTTP_METHODS,
  HttpMethod,
  KeyValueItem,
  ShortcutModel,
  VariableModel,
  createEmptyShortcut,
  generateId
} from '../../data/model/ShortcutModels';

export interface NativeBackupBundle {
  format: string;
  version: number;
  exportedAt: number;
  categories: CategoryModel[];
  shortcuts: ShortcutModel[];
  variables: VariableModel[];
}

export interface ImportParseResult {
  categories: CategoryModel[];
  shortcuts: ShortcutModel[];
  variables: VariableModel[];
  sourceFormat: 'harmony' | 'android_http_shortcuts';
}

interface AndroidHeader {
  key?: string;
  value?: string;
}

interface AndroidShortcutRaw {
  id?: string;
  name?: string;
  description?: string;
  method?: string;
  url?: string;
  bodyContent?: string;
  contentType?: string;
  authentication?: string;
  username?: string;
  password?: string;
  authToken?: string;
  timeout?: number;
  followRedirects?: boolean;
  headers?: AndroidHeader[];
}

interface AndroidCategoryRaw {
  id?: string;
  name?: string;
  shortcuts?: AndroidShortcutRaw[];
}

interface AndroidVariableRaw {
  id?: string;
  key?: string;
  title?: string;
  type?: string;
  value?: string;
}

interface AndroidBackupRaw {
  categories?: AndroidCategoryRaw[];
  variables?: AndroidVariableRaw[];
}

export class BackupManager {
  static exportToJson(
    categories: CategoryModel[],
    shortcuts: ShortcutModel[],
    variables: VariableModel[]
  ): string {
    const bundle: NativeBackupBundle = {
      format: 'http_shortcuts_harmony',
      version: 1,
      exportedAt: Date.now(),
      categories,
      shortcuts,
      variables
    };
    return JSON.stringify(bundle, null, 2);
  }

  static parseImportJson(rawJson: string): ImportParseResult {
    const parsedObj: Object = JSON.parse(rawJson);
    const parsed = parsedObj as Record<string, Object>;
    if (parsed['format'] === 'http_shortcuts_harmony') {
      const nativeBundle = parsedObj as NativeBackupBundle;
      return {
        categories: Array.isArray(nativeBundle.categories) ? nativeBundle.categories : [],
        shortcuts: Array.isArray(nativeBundle.shortcuts) ? nativeBundle.shortcuts : [],
        variables: Array.isArray(nativeBundle.variables) ? nativeBundle.variables : [],
        sourceFormat: 'harmony'
      };
    }

    // 兼容 Android 原版 Waboodoo/HTTP-Shortcuts 导出的 JSON 结构
    const androidBundle = parsedObj as AndroidBackupRaw;
    const categories: CategoryModel[] = [];
    const shortcuts: ShortcutModel[] = [];
    const variables: VariableModel[] = [];

    if (Array.isArray(androidBundle.categories)) {
      let catIdx = 0;
      for (const rawCat of androidBundle.categories) {
        const catId = rawCat.id ?? generateId('cat');
        categories.push({
          id: catId,
          name: rawCat.name ?? `导入分类 ${catIdx + 1}`,
          iconSymbol: 'sys.symbol.bolt_fill',
          sortOrder: catIdx
        });
        catIdx++;

        if (Array.isArray(rawCat.shortcuts)) {
          let scIdx = 0;
          for (const rawSc of rawCat.shortcuts) {
            const sc = createEmptyShortcut(catId);
            sc.id = rawSc.id ?? generateId('sc');
            sc.name = rawSc.name ?? '未命名快捷方式';
            sc.description = rawSc.description ?? '';
            const methodCandidate = (rawSc.method ?? 'GET').toUpperCase() as HttpMethod;
            sc.method = HTTP_METHODS.includes(methodCandidate) ? methodCandidate : 'GET';
            sc.url = rawSc.url ?? 'https://';
            sc.body = rawSc.bodyContent ?? '';
            if (sc.body.length > 0) {
              const ct = (rawSc.contentType ?? '').toLowerCase();
              if (ct.includes('json')) {
                sc.bodyType = 'json';
              } else if (ct.includes('form')) {
                sc.bodyType = 'form';
              } else {
                sc.bodyType = 'raw';
              }
            }
            if (rawSc.authentication === 'basic') {
              sc.authType = 'basic';
              sc.authUsername = rawSc.username ?? '';
              sc.authPassword = rawSc.password ?? '';
            } else if (rawSc.authentication === 'bearer') {
              sc.authType = 'bearer';
              sc.authToken = rawSc.authToken ?? '';
            }
            if (typeof rawSc.timeout === 'number' && rawSc.timeout > 0) {
              sc.timeoutMs = rawSc.timeout;
            }
            sc.followRedirects = rawSc.followRedirects !== false;
            const headers: KeyValueItem[] = [];
            if (Array.isArray(rawSc.headers)) {
              for (const h of rawSc.headers) {
                if (h.key) {
                  headers.push({ key: h.key, value: h.value ?? '', enabled: true });
                }
              }
            }
            sc.headers = headers;
            sc.sortOrder = scIdx++;
            shortcuts.push(sc);
          }
        }
      }
    }

    if (Array.isArray(androidBundle.variables)) {
      for (const rawVar of androidBundle.variables) {
        if (!rawVar.key) {
          continue;
        }
        const rawType = (rawVar.type ?? 'constant').toLowerCase();
        const mappedType = rawType === 'password'
          ? 'password'
          : rawType === 'number'
            ? 'number'
            : rawType === 'select'
              ? 'select'
              : rawType === 'date'
                ? 'date'
                : rawType === 'text'
                  ? 'text'
                  : 'constant';
        variables.push({
          id: rawVar.id ?? generateId('var'),
          key: rawVar.key,
          title: rawVar.title ?? rawVar.key,
          type: mappedType,
          value: rawVar.value ?? '',
          options: [],
          rememberValue: true,
          updatedAt: Date.now()
        });
      }
    }

    return {
      categories,
      shortcuts,
      variables,
      sourceFormat: 'android_http_shortcuts'
    };
  }
}
