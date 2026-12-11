export type HttpMethod = 'GET' | 'POST' | 'PUT' | 'PATCH' | 'DELETE' | 'HEAD' | 'OPTIONS';

export type AuthType = 'none' | 'basic' | 'bearer';

export type BodyType = 'none' | 'json' | 'form' | 'raw';

export type ResponseDisplayMode = 'toast' | 'sheet' | 'fullscreen' | 'silent';

export type VariableType = 'constant' | 'text' | 'password' | 'number' | 'select' | 'date' | 'timestamp';

export type TriggerSource = 'app' | 'widget' | 'xiaoyi' | 'shortcut' | 'share';

export interface KeyValueItem {
  key: string;
  value: string;
  enabled: boolean;
}

export interface CategoryModel {
  id: string;
  name: string;
  iconSymbol: string;
  sortOrder: number;
}

export interface ShortcutModel {
  id: string;
  categoryId: string;
  name: string;
  description: string;
  method: HttpMethod;
  url: string;
  queryParams: KeyValueItem[];
  headers: KeyValueItem[];
  bodyType: BodyType;
  body: string;
  authType: AuthType;
  authUsername: string;
  authPassword: string;
  authToken: string;
  timeoutMs: number;
  followRedirects: boolean;
  responseMode: ResponseDisplayMode;
  iconSymbol: string;
  iconColor: string;
  sortOrder: number;
  createdAt: number;
  updatedAt: number;
  lastStatusCode: number;
  lastExecutedAt: number;
}

export interface VariableModel {
  id: string;
  key: string;
  title: string;
  type: VariableType;
  value: string;
  options: string[];
  rememberValue: boolean;
  updatedAt: number;
}

export interface ExecutionHistoryModel {
  id: string;
  shortcutId: string;
  shortcutName: string;
  method: HttpMethod;
  resolvedUrl: string;
  requestHeadersJson: string;
  requestBody: string;
  statusCode: number;
  responseHeadersJson: string;
  responseBody: string;
  durationMs: number;
  success: boolean;
  errorMessage: string;
  triggerSource: TriggerSource;
  executedAt: number;
}

export interface WidgetBindingModel {
  formId: string;
  formName: string;
  dimension: string;
  shortcutIds: string[];
  updatedAt: number;
}

export interface ShortcutExecutionResult {
  shortcutId: string;
  shortcutName: string;
  method: HttpMethod;
  resolvedUrl: string;
  statusCode: number;
  responseHeaders: Record<string, string>;
  responseBody: string;
  durationMs: number;
  success: boolean;
  errorMessage: string;
  executedAt: number;
}

export interface IconPreset {
  name: string;
  label: string;
}

export const HTTP_METHODS: HttpMethod[] = ['GET', 'POST', 'PUT', 'PATCH', 'DELETE', 'HEAD', 'OPTIONS'];

export const COLOR_PRESETS: string[] = [
  '#2D6CDF',
  '#3B82F6',
  '#14919B',
  '#2E9B6F',
  '#5B6AD0',
  '#8B5CF6',
  '#D96B52',
  '#D68A38',
  '#C8556B',
  '#3F4856'
];

export function getGradientEndColor(primary: string): string {
  switch (primary) {
    case '#2D6CDF':
      return '#1D4BB8';
    case '#3B82F6':
      return '#2259D6';
    case '#14919B':
      return '#0D6C75';
    case '#2E9B6F':
      return '#1F7A55';
    case '#5B6AD0':
      return '#414DB0';
    case '#8B5CF6':
      return '#683CD2';
    case '#D96B52':
      return '#B54D37';
    case '#D68A38':
      return '#B26C20';
    case '#C8556B':
      return '#A13A4F';
    case '#3F4856':
      return '#272E38';
    default:
      return '#1D4BB8';
  }
}

export const SYMBOL_ICON_PRESETS: IconPreset[] = [
  { name: 'sys.symbol.bolt_fill', label: '闪电' },
  { name: 'sys.symbol.globe_badge_heart', label: '网络' },
  { name: 'sys.symbol.paperplane_fill', label: '发送' },
  { name: 'sys.symbol.house_fill', label: '家居' },
  { name: 'sys.symbol.lightbulb_fill', label: '灯光' },
  { name: 'sys.symbol.power', label: '开关' },
  { name: 'sys.symbol.cloud_fill', label: '云端' },
  { name: 'sys.symbol.bell_fill', label: '通知' },
  { name: 'sys.symbol.gearshape_fill', label: '系统' },
  { name: 'sys.symbol.terminal', label: '终端' },
  { name: 'sys.symbol.lock_fill', label: '安全' },
  { name: 'sys.symbol.arrow_clockwise', label: '刷新' }
];

export function generateId(prefix: string): string {
  const rand = Math.floor(Math.random() * 1000000).toString(36);
  return `${prefix}_${Date.now().toString(36)}_${rand}`;
}

export function createEmptyShortcut(categoryId: string): ShortcutModel {
  const now = Date.now();
  return {
    id: generateId('sc'),
    categoryId,
    name: '',
    description: '',
    method: 'GET',
    url: 'https://',
    queryParams: [],
    headers: [],
    bodyType: 'none',
    body: '',
    authType: 'none',
    authUsername: '',
    authPassword: '',
    authToken: '',
    timeoutMs: 15000,
    followRedirects: true,
    responseMode: 'sheet',
    iconSymbol: 'lucide:zap',
    iconColor: '#2D6CDF',
    sortOrder: 0,
    createdAt: now,
    updatedAt: now,
    lastStatusCode: 0,
    lastExecutedAt: 0
  };
}

export function getMethodColor(method: HttpMethod): string {
  switch (method) {
    case 'GET':
      return '#0A59F7';
    case 'POST':
      return '#64BB5C';
    case 'PUT':
      return '#E8A02A';
    case 'PATCH':
      return '#00A6A6';
    case 'DELETE':
      return '#E84026';
    case 'HEAD':
      return '#AC49F5';
    case 'OPTIONS':
      return '#546E7A';
  }
}
