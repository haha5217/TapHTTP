import { common } from '@kit.AbilityKit';
import { util } from '@kit.ArkTS';
import { fileIo, picker } from '@kit.CoreFileKit';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { rcp } from '@kit.RemoteCommunicationKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const DOMAIN = 0x0009;
const TAG = 'IconLibraryManager';

interface LucideIndexRaw {
  total: number;
  popular: string[];
  zh: Record<string, string>;
  all: string[];
}

interface IconifySearchResponse {
  icons?: string[];
  total?: number;
}

const ZH_TO_EN_MAP: Record<string, string> = {
  '电梯': 'elevator',
  '升降梯': 'elevator',
  '空调': 'air-conditioner',
  '冷气': 'air-conditioner',
  '窗帘': 'curtains',
  '百叶窗': 'blinds',
  '扫地机': 'robot-vacuum',
  '扫地机器人': 'robot-vacuum',
  '吸尘器': 'vacuum',
  '车库': 'garage',
  '门禁': 'door',
  '开门': 'door-open',
  '门锁': 'lock',
  '锁': 'lock',
  '解锁': 'lock-open',
  '灯': 'lightbulb',
  '灯光': 'lightbulb',
  '台灯': 'lamp',
  '吊灯': 'chandelier',
  '开关': 'power',
  '电源': 'power',
  '插座': 'power-plug',
  '电视': 'television',
  '投影仪': 'projector',
  '音箱': 'speaker',
  '音响': 'speaker',
  '路由器': 'router',
  '网络': 'wifi',
  '冰箱': 'fridge',
  '洗衣机': 'washing-machine',
  '烘干机': 'tumble-dryer',
  '热水器': 'water-boiler',
  '加湿器': 'air-humidifier',
  '净化器': 'air-purifier',
  '风扇': 'fan',
  '新风': 'air-filter',
  '摄像头': 'cctv',
  '监控': 'cctv',
  '门铃': 'doorbell',
  '报警': 'alarm',
  '通知': 'bell',
  '消息': 'message',
  '邮件': 'mail',
  '手机': 'cellphone',
  '电脑': 'laptop',
  '服务器': 'server',
  '打印': 'printer',
  '打印机': 'printer',
  '快递': 'package',
  '打卡': 'clock-check',
  '闹钟': 'alarm',
  '日历': 'calendar',
  '天气': 'weather',
  '温度': 'thermometer',
  '浇花': 'watering-can',
  '植物': 'flower',
  '宠物': 'paw',
  '猫': 'cat',
  '狗': 'dog',
  '汽车': 'car',
  '充电': 'ev-station',
  '咖啡': 'coffee',
  '音乐': 'music',
  '电影': 'movie',
  '游戏': 'gamepad',
  '股票': 'chart-line',
  '支付': 'credit-card',
  '导航': 'navigation',
  '地图': 'map',
  '书': 'book',
  '文件': 'file',
  '云': 'cloud',
  '下载': 'download',
  '上传': 'upload',
  '刷新': 'refresh',
  '搜索': 'magnify',
  '设置': 'cog',
  '机器人': 'robot',
  '闪电': 'flash',
  '家': 'home',
  '卧室': 'bed',
  '客厅': 'sofa',
  '厨房': 'stove',
  '浴室': 'shower'
};

export class IconLibraryManager {
  private static loaded: boolean = false;
  private static totalCount: number = 0;
  private static popularNames: string[] = [];
  private static allNames: string[] = [];
  private static zhKeywords: Record<string, string> = {};

  static ensureLoaded(context: common.Context): void {
    if (IconLibraryManager.loaded) {
      return;
    }
    try {
      const bytes = context.resourceManager.getRawFileContentSync('lucide_index.json');
      const decoder = util.TextDecoder.create('utf-8');
      const text = decoder.decodeToString(bytes);
      const parsed: Object = JSON.parse(text);
      const data = parsed as LucideIndexRaw;
      IconLibraryManager.totalCount = data.total ?? 0;
      IconLibraryManager.popularNames = Array.isArray(data.popular) ? data.popular : [];
      IconLibraryManager.allNames = Array.isArray(data.all) ? data.all : [];
      IconLibraryManager.zhKeywords = data.zh ?? {};
      IconLibraryManager.loaded = true;
    } catch (e) {
      hilog.error(DOMAIN, TAG, 'Failed to load lucide_index.json');
    }
  }

  static getTotalCount(): number {
    return IconLibraryManager.totalCount;
  }

  static searchLocal(query: string): string[] {
    const q = query.trim().toLowerCase();
    if (q.length === 0) {
      return IconLibraryManager.allNames;
    }
    const matches: string[] = [];
    for (const name of IconLibraryManager.allNames) {
      const zh = IconLibraryManager.zhKeywords[name] ?? '';
      if (name.includes(q) || zh.includes(q)) {
        matches.push(name);
      }
    }
    return matches;
  }

  static translateQueryToEnglish(raw: string): string {
    const trimmed = raw.trim();
    if (trimmed.length === 0) {
      return '';
    }
    if (ZH_TO_EN_MAP[trimmed] !== undefined) {
      return ZH_TO_EN_MAP[trimmed];
    }
    for (const key of Object.keys(ZH_TO_EN_MAP)) {
      if (trimmed.includes(key)) {
        return ZH_TO_EN_MAP[key];
      }
    }
    return trimmed;
  }

  static async searchOnline(rawQuery: string): Promise<string[]> {
    const query = IconLibraryManager.translateQueryToEnglish(rawQuery);
    if (query.length === 0) {
      return [];
    }
    const url = `https://api.iconify.design/search?query=${encodeURIComponent(query)}&limit=48`;
    const session = rcp.createSession({
      requestConfiguration: {
        transfer: {
          timeout: { connectMs: 10000, transferMs: 10000 }
        }
      }
    });
    try {
      const resp = await session.fetch(new rcp.Request(url, 'GET'));
      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        const body = resp.toString() ?? '';
        const parsed: Object = JSON.parse(body);
        const data = parsed as IconifySearchResponse;
        return Array.isArray(data.icons) ? data.icons : [];
      }
      return [];
    } catch (e) {
      hilog.error(DOMAIN, TAG, 'Iconify search failed');
      return [];
    } finally {
      session.close();
    }
  }

  static getOnlineSvgUrl(iconId: string): string {
    const parts = iconId.split(':');
    if (parts.length !== 2) {
      return '';
    }
    return `https://api.iconify.design/${parts[0]}/${parts[1]}.svg?color=%23ffffff`;
  }

  static async downloadOnlineIcon(context: common.Context, iconId: string): Promise<string | null> {
    const url = IconLibraryManager.getOnlineSvgUrl(iconId);
    if (url.length === 0) {
      return null;
    }
    const session = rcp.createSession({
      requestConfiguration: {
        transfer: {
          timeout: { connectMs: 10000, transferMs: 10000 }
        }
      }
    });
    try {
      const resp = await session.fetch(new rcp.Request(url, 'GET'));
      if (resp.statusCode < 200 || resp.statusCode >= 300) {
        return null;
      }
      const svgText = resp.toString() ?? '';
      if (!svgText.includes('<svg')) {
        return null;
      }
      const iconDir = `${context.filesDir}/custom_icons`;
      if (!fileIo.accessSync(iconDir)) {
        fileIo.mkdirSync(iconDir);
      }
      const safeName = iconId.replace(/[^a-zA-Z0-9_-]/g, '_');
      const destPath = `${iconDir}/online_${safeName}.svg`;
      const dstFile = fileIo.openSync(destPath, fileIo.OpenMode.CREATE | fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC);
      try {
        fileIo.writeSync(dstFile.fd, svgText);
      } finally {
        fileIo.closeSync(dstFile);
      }
      return `custom:file://${destPath}`;
    } catch (e) {
      hilog.error(DOMAIN, TAG, 'downloadOnlineIcon failed');
      return null;
    } finally {
      session.close();
    }
  }

  static async pickCustomIconFromGallery(context: common.Context): Promise<string | null> {
    try {
      const photoPicker = new photoAccessHelper.PhotoViewPicker();
      const options = new photoAccessHelper.PhotoSelectOptions();
      options.MIMEType = photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE;
      options.maxSelectNumber = 1;
      const result = await photoPicker.select(options);
      if (result.photoUris.length === 0) {
        return null;
      }
      return IconLibraryManager.copyUriToSandbox(context, result.photoUris[0], 'png');
    } catch (e) {
      hilog.error(DOMAIN, TAG, 'pickCustomIconFromGallery failed');
      return null;
    }
  }

  static async pickCustomIconFromFiles(context: common.Context): Promise<string | null> {
    try {
      const docPicker = new picker.DocumentViewPicker(context);
      const options = new picker.DocumentSelectOptions();
      options.maxSelectNumber = 1;
      options.fileSuffixFilters = ['.png', '.jpg', '.jpeg', '.webp', '.svg'];
      const uris = await docPicker.select(options);
      if (uris.length === 0) {
        return null;
      }
      const uri = uris[0];
      const lower = uri.toLowerCase();
      const ext = lower.endsWith('.svg') ? 'svg' : (lower.endsWith('.jpg') || lower.endsWith('.jpeg') ? 'jpg' : 'png');
      return IconLibraryManager.copyUriToSandbox(context, uri, ext);
    } catch (e) {
      hilog.error(DOMAIN, TAG, 'pickCustomIconFromFiles failed');
      return null;
    }
  }

  private static copyUriToSandbox(context: common.Context, srcUri: string, ext: string): string | null {
    try {
      const iconDir = `${context.filesDir}/custom_icons`;
      if (!fileIo.accessSync(iconDir)) {
        fileIo.mkdirSync(iconDir);
      }
      const destPath = `${iconDir}/icon_${Date.now()}.${ext}`;
      const srcFile = fileIo.openSync(srcUri, fileIo.OpenMode.READ_ONLY);
      const dstFile = fileIo.openSync(destPath, fileIo.OpenMode.CREATE | fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC);
      try {
        fileIo.copyFileSync(srcFile.fd, dstFile.fd);
      } finally {
        fileIo.closeSync(srcFile);
        fileIo.closeSync(dstFile);
      }
      return `custom:file://${destPath}`;
    } catch (e) {
      hilog.error(DOMAIN, TAG, 'copyUriToSandbox failed');
      return null;
    }
  }
}
