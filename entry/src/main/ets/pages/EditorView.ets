import { common } from '@kit.AbilityKit';
import {
  AuthType,
  BodyType,
  COLOR_PRESETS,
  CategoryModel,
  HTTP_METHODS,
  HttpMethod,
  KeyValueItem,
  ResponseDisplayMode,
  ShortcutModel,
  VariableModel,
  getMethodColor
} from '../data/model/ShortcutModels';
import { IconLibraryManager } from '../core/icon/IconLibraryManager';
import { ShortcutIcon } from '../components/ShortcutIcon';

type EditorSubPage = 'main' | 'appearance' | 'headers_query' | 'body' | 'auth' | 'advanced';

@ComponentV2
export struct EditorView {
  @Param @Require initialShortcut: ShortcutModel;
  @Param @Require categories: CategoryModel[];
  @Param @Require variables: VariableModel[];
  @Param onSave: (shortcut: ShortcutModel) => void = () => {};
  @Param onCancel: () => void = () => {};

  @Local subPage: EditorSubPage = 'main';

  @Local name: string = '';
  @Local description: string = '';
  @Local categoryId: string = 'cat_default';
  @Local method: HttpMethod = 'GET';
  @Local url: string = 'https://';
  @Local queryParams: KeyValueItem[] = [];
  @Local headers: KeyValueItem[] = [];
  @Local bodyType: BodyType = 'none';
  @Local body: string = '';
  @Local authType: AuthType = 'none';
  @Local authUsername: string = '';
  @Local authPassword: string = '';
  @Local authToken: string = '';
  @Local timeoutSec: string = '15';
  @Local followRedirects: boolean = true;
  @Local responseMode: ResponseDisplayMode = 'sheet';
  @Local iconSymbol: string = 'lucide:zap';
  @Local iconColor: string = '#0A59F7';

  @Local iconSearch: string = '';
  @Local iconTab: number = 0; // 0 = 内置精选, 1 = 在线搜索 (Iconify)
  @Local totalIconCount: number = 0;
  @Local onlineQuery: string = '';
  @Local onlineResults: string[] = [];
  @Local onlineLoading: boolean = false;
  @Local onlineDownloadingId: string = '';

  aboutToAppear(): void {
    const ctx = this.getUIContext().getHostContext() as common.Context | undefined;
    if (ctx !== undefined) {
      IconLibraryManager.ensureLoaded(ctx);
      this.totalIconCount = IconLibraryManager.getTotalCount();
    }
    const sc = this.initialShortcut;
    this.subPage = 'main';
    this.name = sc.name;
    this.description = sc.description;
    this.categoryId = sc.categoryId;
    this.method = sc.method;
    this.url = sc.url;
    this.queryParams = sc.queryParams.map((item: KeyValueItem): KeyValueItem => ({
      key: item.key,
      value: item.value,
      enabled: item.enabled
    }));
    this.headers = sc.headers.map((item: KeyValueItem): KeyValueItem => ({
      key: item.key,
      value: item.value,
      enabled: item.enabled
    }));
    this.bodyType = sc.bodyType;
    this.body = sc.body;
    this.authType = sc.authType;
    this.authUsername = sc.authUsername;
    this.authPassword = sc.authPassword;
    this.authToken = sc.authToken;
    this.timeoutSec = Math.max(1, Math.round(sc.timeoutMs / 1000)).toString();
    this.followRedirects = sc.followRedirects;
    this.responseMode = sc.responseMode;
    this.iconSymbol = sc.iconSymbol;
    this.iconColor = sc.iconColor;
  }

  private handleSave(): void {
    const trimmedName = this.name.trim();
    const finalName = trimmedName.length > 0 ? trimmedName : `${this.method} 请求`;
    const timeoutNum = Number(this.timeoutSec);
    const timeoutMs = !Number.isNaN(timeoutNum) && timeoutNum > 0 ? timeoutNum * 1000 : 15000;

    const updated: ShortcutModel = {
      id: this.initialShortcut.id,
      categoryId: this.categoryId,
      name: finalName,
      description: this.description.trim(),
      method: this.method,
      url: this.url.trim(),
      queryParams: this.queryParams.filter((q: KeyValueItem) => q.key.trim().length > 0),
      headers: this.headers.filter((h: KeyValueItem) => h.key.trim().length > 0),
      bodyType: this.bodyType,
      body: this.body,
      authType: this.authType,
      authUsername: this.authUsername,
      authPassword: this.authPassword,
      authToken: this.authToken,
      timeoutMs,
      followRedirects: this.followRedirects,
      responseMode: this.responseMode,
      iconSymbol: this.iconSymbol,
      iconColor: this.iconColor,
      sortOrder: this.initialShortcut.sortOrder,
      createdAt: this.initialShortcut.createdAt,
      updatedAt: Date.now(),
      lastStatusCode: this.initialShortcut.lastStatusCode,
      lastExecutedAt: this.initialShortcut.lastExecutedAt
    };
    this.onSave(updated);
  }

  private getSubPageTitle(): string {
    switch (this.subPage) {
      case 'appearance':
        return '图标与颜色';
      case 'headers_query':
        return '请求头与参数';
      case 'body':
        return '请求体';
      case 'auth':
        return '身份认证';
      case 'advanced':
        return '高级设置';
      default:
        return this.initialShortcut.name.length > 0 ? '编辑快捷方式' : '新建快捷方式';
    }
  }

  private getHeadersQuerySummary(): string {
    const hCount = this.headers.filter((h: KeyValueItem) => h.key.trim().length > 0).length;
    const qCount = this.queryParams.filter((q: KeyValueItem) => q.key.trim().length > 0).length;
    if (hCount === 0 && qCount === 0) {
      return '未设置';
    }
    const parts: string[] = [];
    if (hCount > 0) {
      parts.push(`Header ${hCount}`);
    }
    if (qCount > 0) {
      parts.push(`Query ${qCount}`);
    }
    return parts.join(' · ');
  }

  private getBodySummary(): string {
    if (this.bodyType === 'none') {
      return '无';
    }
    return this.bodyType.toUpperCase();
  }

  private getAuthSummary(): string {
    if (this.authType === 'basic') {
      return 'Basic';
    }
    if (this.authType === 'bearer') {
      return 'Bearer';
    }
    return '无';
  }

  private getAdvancedSummary(): string {
    const modeLabel = this.responseMode === 'sheet' ? '弹窗' : (this.responseMode === 'toast' ? '轻提示' : '静默');
    return `${modeLabel} · ${this.timeoutSec || '15'}s`;
  }

  @Builder
  menuRow(title: string, summary: string, target: EditorSubPage) {
    Row({ space: 8 }) {
      Text(title)
        .fontSize(15)
        .fontColor($r('app.color.text_primary'))
        .layoutWeight(1)
      Text(summary)
        .fontSize(13)
        .fontColor($r('app.color.text_secondary'))
      SymbolGlyph($r('sys.symbol.chevron_right'))
        .fontSize(16)
        .fontColor([$r('app.color.text_tertiary')])
    }
    .width('100%')
    .padding({ top: 12, bottom: 12 })
    .onClick(() => {
      this.subPage = target;
    })
  }

  @Builder
  mainFormContent() {
    Column({ space: 14 }) {
      // 核心必填卡片：名称、方法、URL
      Column({ space: 12 }) {
        TextInput({ placeholder: '名称', text: this.name })
          .height(44)
          .borderRadius(12)
          .backgroundColor($r('app.color.card_surface_subtle'))
          .onChange((val: string) => {
            this.name = val;
          })

        Scroll() {
          Row({ space: 8 }) {
            ForEach(HTTP_METHODS, (m: HttpMethod) => {
              Button(m)
                .type(ButtonType.Capsule)
                .height(32)
                .fontSize(12)
                .fontWeight(FontWeight.Bold)
                .backgroundColor(this.method === m ? getMethodColor(m) : $r('app.color.card_surface_subtle'))
                .fontColor(this.method === m ? Color.White : $r('app.color.text_primary'))
                .onClick(() => {
                  this.method = m;
                })
            }, (m: HttpMethod) => m)
          }
        }
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
        .width('100%')

        TextInput({ placeholder: 'https://...', text: this.url })
          .height(44)
          .borderRadius(12)
          .backgroundColor($r('app.color.card_surface_subtle'))
          .onChange((val: string) => {
            this.url = val;
          })
      }
      .width('100%')
      .padding(14)
      .backgroundColor($r('app.color.card_background'))
      .borderRadius(20)

      // 分组选择（支持不分组）
      Row({ space: 10 }) {
        Text('分组')
          .fontSize(14)
          .fontColor($r('app.color.text_secondary'))
        Scroll() {
          Row({ space: 8 }) {
            Button('不分组')
              .type(ButtonType.Capsule)
              .height(30)
              .fontSize(12)
              .backgroundColor(
                this.categoryId === ''
                  ? $r('app.color.brand_primary')
                  : $r('app.color.card_surface_subtle')
              )
              .fontColor(this.categoryId === '' ? Color.White : $r('app.color.text_primary'))
              .onClick(() => {
                this.categoryId = '';
              })

            ForEach(this.categories, (cat: CategoryModel) => {
              Button(cat.name)
                .type(ButtonType.Capsule)
                .height(30)
                .fontSize(12)
                .backgroundColor(
                  this.categoryId === cat.id
                    ? $r('app.color.brand_primary')
                    : $r('app.color.card_surface_subtle')
                )
                .fontColor(this.categoryId === cat.id ? Color.White : $r('app.color.text_primary'))
                .onClick(() => {
                  this.categoryId = cat.id;
                })
            }, (cat: CategoryModel) => cat.id)
          }
        }
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
        .layoutWeight(1)
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 12, bottom: 12 })
      .backgroundColor($r('app.color.card_background'))
      .borderRadius(20)

      // 二级选项入口列表
      Column() {
        // 外观（带当前小图标预览）
        Row({ space: 10 }) {
          Text('图标与颜色')
            .fontSize(15)
            .fontColor($r('app.color.text_primary'))
            .layoutWeight(1)
          ShortcutIcon({ iconValue: this.iconSymbol, bgColor: this.iconColor, badgeSize: 26 })
          SymbolGlyph($r('sys.symbol.chevron_right'))
            .fontSize(16)
            .fontColor([$r('app.color.text_tertiary')])
        }
        .width('100%')
        .padding({ top: 12, bottom: 12 })
        .onClick(() => {
          this.subPage = 'appearance';
        })

        Divider().color($r('app.color.divider_color'))
        this.menuRow('请求头与参数', this.getHeadersQuerySummary(), 'headers_query')

        if (this.method !== 'GET' && this.method !== 'HEAD') {
          Divider().color($r('app.color.divider_color'))
          this.menuRow('请求体', this.getBodySummary(), 'body')
        }

        Divider().color($r('app.color.divider_color'))
        this.menuRow('身份认证', this.getAuthSummary(), 'auth')

        Divider().color($r('app.color.divider_color'))
        this.menuRow('高级设置', this.getAdvancedSummary(), 'advanced')
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 4, bottom: 4 })
      .backgroundColor($r('app.color.card_background'))
      .borderRadius(20)
    }
  }

  private async handleUploadFromGallery(): Promise<void> {
    const ctx = this.getUIContext().getHostContext() as common.Context | undefined;
    if (ctx === undefined) {
      return;
    }
    const imported = await IconLibraryManager.pickCustomIconFromGallery(ctx);
    if (imported !== null) {
      this.iconSymbol = imported;
    }
  }

  private async handleUploadFromFiles(): Promise<void> {
    const ctx = this.getUIContext().getHostContext() as common.Context | undefined;
    if (ctx === undefined) {
      return;
    }
    const imported = await IconLibraryManager.pickCustomIconFromFiles(ctx);
    if (imported !== null) {
      this.iconSymbol = imported;
    }
  }

  private getDisplayedLucideIcons(): string[] {
    return IconLibraryManager.searchLocal(this.iconSearch);
  }

  private async runOnlineSearch(keyword: string): Promise<void> {
    const q = keyword.trim();
    if (q.length === 0) {
      return;
    }
    this.onlineQuery = q;
    this.onlineLoading = true;
    try {
      this.onlineResults = await IconLibraryManager.searchOnline(q);
    } finally {
      this.onlineLoading = false;
    }
  }

  private async selectOnlineIcon(iconId: string): Promise<void> {
    const ctx = this.getUIContext().getHostContext() as common.Context | undefined;
    if (ctx === undefined) {
      return;
    }
    this.onlineDownloadingId = iconId;
    try {
      const saved = await IconLibraryManager.downloadOnlineIcon(ctx, iconId);
      if (saved !== null) {
        this.iconSymbol = saved;
      }
    } finally {
      this.onlineDownloadingId = '';
    }
  }

  @Builder
  appearanceSubPage() {
    Column({ space: 14 }) {
      // 预览 + 自定义上传图标
      Row({ space: 14 }) {
        ShortcutIcon({ iconValue: this.iconSymbol, bgColor: this.iconColor, badgeSize: 58 })

        Row({ space: 8 }) {
          Button('相册上传')
            .type(ButtonType.Capsule)
            .height(36)
            .fontSize(13)
            .backgroundColor($r('app.color.brand_primary_soft'))
            .fontColor($r('app.color.brand_primary'))
            .onClick(() => {
              this.handleUploadFromGallery();
            })

          Button('文件导入')
            .type(ButtonType.Capsule)
            .height(36)
            .fontSize(13)
            .backgroundColor($r('app.color.card_surface_subtle'))
            .fontColor($r('app.color.text_primary'))
            .onClick(() => {
              this.handleUploadFromFiles();
            })
        }
        .layoutWeight(1)
        .justifyContent(FlexAlign.End)
      }
      .width('100%')
      .padding(16)
      .backgroundColor($r('app.color.card_background'))
      .borderRadius(20)

      // 颜色
      Column({ space: 10 }) {
        Text('背景颜色')
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.text_secondary'))
          .width('100%')
        Scroll() {
          Row({ space: 12 }) {
            ForEach(COLOR_PRESETS, (color: string) => {
              Stack() {
                Circle().width(34).height(34).fill(color)
                if (this.iconColor === color) {
                  Circle().width(11).height(11).fill(Color.White)
                }
              }
              .onClick(() => {
                this.iconColor = color;
              })
            }, (c: string) => c)
          }
        }
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
        .width('100%')
      }
      .width('100%')
      .padding(16)
      .backgroundColor($r('app.color.card_background'))
      .borderRadius(20)

      // 内置精选 (260) / 在线图标库 (Iconify 20万+)
      Column({ space: 12 }) {
        Row({ space: 8 }) {
          Button(`内置 (${this.totalIconCount})`)
            .type(ButtonType.Capsule)
            .height(32)
            .fontSize(12)
            .layoutWeight(1)
            .backgroundColor(this.iconTab === 0 ? $r('app.color.brand_primary') : $r('app.color.card_surface_subtle'))
            .fontColor(this.iconTab === 0 ? Color.White : $r('app.color.text_primary'))
            .onClick(() => {
              this.iconTab = 0;
            })

          Button('在线图标')
            .type(ButtonType.Capsule)
            .height(32)
            .fontSize(12)
            .layoutWeight(1)
            .backgroundColor(this.iconTab === 1 ? $r('app.color.brand_primary') : $r('app.color.card_surface_subtle'))
            .fontColor(this.iconTab === 1 ? Color.White : $r('app.color.text_primary'))
            .onClick(() => {
              this.iconTab = 1;
              if (this.onlineResults.length === 0 && !this.onlineLoading) {
                this.runOnlineSearch('电梯');
              }
            })
        }
        .width('100%')

        if (this.iconTab === 0) {
          Search({ placeholder: '搜索内置图标（如 灯、门、wifi）', value: this.iconSearch })
            .height(38)
            .backgroundColor($r('app.color.card_surface_subtle'))
            .onChange((val: string) => {
              this.iconSearch = val;
            })

          Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Start }) {
            ForEach(this.getDisplayedLucideIcons(), (iconName: string) => {
              Column() {
                Image($rawfile(`lucide/${iconName}.svg`))
                  .width(23)
                  .height(23)
                  .objectFit(ImageFit.Contain)
              }
              .width(46)
              .height(46)
              .justifyContent(FlexAlign.Center)
              .borderRadius(13)
              .margin({ right: 8, bottom: 8 })
              .backgroundColor(
                this.iconSymbol === `lucide:${iconName}` ? this.iconColor : '#3F4856'
              )
              .onClick(() => {
                this.iconSymbol = `lucide:${iconName}`;
              })
            }, (name: string) => name)
          }
          .width('100%')
        } else {
          // 在线图标搜索（Iconify）
          Row({ space: 8 }) {
            Search({ placeholder: '搜索 20万+ 图标（如 电梯、空调、窗帘）', value: this.onlineQuery })
              .height(38)
              .layoutWeight(1)
              .backgroundColor($r('app.color.card_surface_subtle'))
              .onChange((val: string) => {
                this.onlineQuery = val;
              })
              .onSubmit((val: string) => {
                this.runOnlineSearch(val);
              })

            Button('搜索')
              .type(ButtonType.Capsule)
              .height(36)
              .fontSize(12)
              .backgroundColor($r('app.color.brand_primary'))
              .fontColor(Color.White)
              .onClick(() => {
                this.runOnlineSearch(this.onlineQuery);
              })
          }
          .width('100%')

          // 常用在线搜索词
          Scroll() {
            Row({ space: 6 }) {
              ForEach(['电梯', '空调', '窗帘', '扫地机', '车库', '门禁', '投影仪', '咖啡'], (kw: string) => {
                Button(kw)
                  .type(ButtonType.Capsule)
                  .height(28)
                  .fontSize(12)
                  .backgroundColor($r('app.color.card_surface_subtle'))
                  .fontColor($r('app.color.text_primary'))
                  .onClick(() => {
                    this.runOnlineSearch(kw);
                  })
              }, (kw: string) => kw)
            }
          }
          .scrollable(ScrollDirection.Horizontal)
          .scrollBar(BarState.Off)
          .width('100%')

          if (this.onlineLoading) {
            Row() {
              LoadingProgress().width(28).height(28).color($r('app.color.brand_primary'))
            }
            .width('100%')
            .height(80)
            .justifyContent(FlexAlign.Center)
          } else if (this.onlineResults.length === 0) {
            Text('未找到图标，可换个中英文关键词')
              .fontSize(12)
              .fontColor($r('app.color.text_tertiary'))
              .padding({ top: 16, bottom: 16 })
          } else {
            Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Start }) {
              ForEach(this.onlineResults, (iconId: string) => {
                Column() {
                  if (this.onlineDownloadingId === iconId) {
                    LoadingProgress().width(20).height(20).color(Color.White)
                  } else {
                    Image(IconLibraryManager.getOnlineSvgUrl(iconId))
                      .width(24)
                      .height(24)
                      .objectFit(ImageFit.Contain)
                  }
                }
                .width(48)
                .height(48)
                .justifyContent(FlexAlign.Center)
                .borderRadius(13)
                .margin({ right: 8, bottom: 8 })
                .backgroundColor('#3F4856')
                .onClick(() => {
                  this.selectOnlineIcon(iconId);
                })
              }, (id: string) => id)
            }
            .width('100%')
          }
        }
      }
      .width('100%')
      .padding(16)
      .backgroundColor($r('app.color.card_background'))
      .borderRadius(20)
    }
  }

  @Builder
  headersQuerySubPage() {
    Column({ space: 14 }) {
      // Headers
      Column({ space: 10 }) {
        Row() {
          Text('Headers')
            .fontSize(15)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('app.color.text_primary'))
            .layoutWeight(1)
          Button('+ 添加')
            .type(ButtonType.Capsule)
            .height(28)
            .fontSize(12)
            .backgroundColor($r('app.color.brand_primary_soft'))
            .fontColor($r('app.color.brand_primary'))
            .onClick(() => {
              this.headers = [...this.headers, { key: '', value: '', enabled: true }];
            })
        }
        .width('100%')

        ForEach(this.headers, (item: KeyValueItem, index: number) => {
          Row({ space: 6 }) {
            TextInput({ placeholder: 'Key', text: item.key })
              .layoutWeight(1)
              .height(38)
              .fontSize(13)
              .borderRadius(10)
              .backgroundColor($r('app.color.card_surface_subtle'))
              .onChange((val: string) => {
                const next = [...this.headers];
                next[index] = { key: val, value: next[index].value, enabled: next[index].enabled };
                this.headers = next;
              })

            TextInput({ placeholder: 'Value', text: item.value })
              .layoutWeight(1)
              .height(38)
              .fontSize(13)
              .borderRadius(10)
              .backgroundColor($r('app.color.card_surface_subtle'))
              .onChange((val: string) => {
                const next = [...this.headers];
                next[index] = { key: next[index].key, value: val, enabled: next[index].enabled };
                this.headers = next;
              })

            Button('删')
              .type(ButtonType.Circle)
              .width(32)
              .height(32)
              .fontSize(12)
              .backgroundColor('#1AE84026')
              .fontColor($r('app.color.status_error'))
              .onClick(() => {
                this.headers = this.headers.filter((_: KeyValueItem, idx: number) => idx !== index);
              })
          }
          .width('100%')
        }, (_: KeyValueItem, index: number) => `hdr_${index}`)
      }
      .width('100%')
      .padding(16)
      .backgroundColor($r('app.color.card_background'))
      .borderRadius(20)

      // Query
      Column({ space: 10 }) {
        Row() {
          Text('Query 参数')
            .fontSize(15)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('app.color.text_primary'))
            .layoutWeight(1)
          Button('+ 添加')
            .type(ButtonType.Capsule)
            .height(28)
            .fontSize(12)
            .backgroundColor($r('app.color.brand_primary_soft'))
            .fontColor($r('app.color.brand_primary'))
            .onClick(() => {
              this.queryParams = [...this.queryParams, { key: '', value: '', enabled: true }];
            })
        }
        .width('100%')

        ForEach(this.queryParams, (item: KeyValueItem, index: number) => {
          Row({ space: 6 }) {
            TextInput({ placeholder: '参数名', text: item.key })
              .layoutWeight(1)
              .height(38)
              .fontSize(13)
              .borderRadius(10)
              .backgroundColor($r('app.color.card_surface_subtle'))
              .onChange((val: string) => {
                const next = [...this.queryParams];
                next[index] = { key: val, value: next[index].value, enabled: next[index].enabled };
                this.queryParams = next;
              })

            TextInput({ placeholder: '参数值', text: item.value })
              .layoutWeight(1)
              .height(38)
              .fontSize(13)
              .borderRadius(10)
              .backgroundColor($r('app.color.card_surface_subtle'))
              .onChange((val: string) => {
                const next = [...this.queryParams];
                next[index] = { key: next[index].key, value: val, enabled: next[index].enabled };
                this.queryParams = next;
              })

            Button('删')
              .type(ButtonType.Circle)
              .width(32)
              .height(32)
              .fontSize(12)
              .backgroundColor('#1AE84026')
              .fontColor($r('app.color.status_error'))
              .onClick(() => {
                this.queryParams = this.queryParams.filter((_: KeyValueItem, idx: number) => idx !== index);
              })
          }
          .width('100%')
        }, (_: KeyValueItem, index: number) => `qry_${index}`)
      }
      .width('100%')
      .padding(16)
      .backgroundColor($r('app.color.card_background'))
      .borderRadius(20)
    }
  }

  @Builder
  bodySubPage() {
    Column({ space: 12 }) {
      Row({ space: 8 }) {
        ForEach(['none', 'json', 'form', 'raw'] as BodyType[], (bt: BodyType) => {
          Button(bt === 'none' ? '无' : bt.toUpperCase())
            .type(ButtonType.Capsule)
            .height(32)
            .fontSize(12)
            .layoutWeight(1)
            .backgroundColor(
              this.bodyType === bt ? $r('app.color.brand_primary') : $r('app.color.card_surface_subtle')
            )
            .fontColor(this.bodyType === bt ? Color.White : $r('app.color.text_primary'))
            .onClick(() => {
              this.bodyType = bt;
            })
        }, (bt: BodyType) => bt)
      }
      .width('100%')

      if (this.bodyType !== 'none') {
        TextArea({
          placeholder: this.bodyType === 'json' ? '{\n  "key": "value"\n}' : '输入内容',
          text: this.body
        })
          .height(220)
          .fontSize(13)
          .fontFamily('monospace')
          .borderRadius(12)
          .backgroundColor($r('app.color.card_surface_subtle'))
          .onChange((val: string) => {
            this.body = val;
          })
      }
    }
    .width('100%')
    .padding(16)
    .backgroundColor($r('app.color.card_background'))
    .borderRadius(20)
  }

  @Builder
  authSubPage() {
    Column({ space: 12 }) {
      Row({ space: 8 }) {
        ForEach(['none', 'basic', 'bearer'] as AuthType[], (at: AuthType) => {
          Button(at === 'none' ? '无' : at === 'basic' ? 'Basic' : 'Bearer')
            .type(ButtonType.Capsule)
            .height(32)
            .fontSize(12)
            .layoutWeight(1)
            .backgroundColor(
              this.authType === at ? $r('app.color.brand_primary') : $r('app.color.card_surface_subtle')
            )
            .fontColor(this.authType === at ? Color.White : $r('app.color.text_primary'))
            .onClick(() => {
              this.authType = at;
            })
        }, (at: AuthType) => at)
      }
      .width('100%')

      if (this.authType === 'basic') {
        TextInput({ placeholder: '用户名', text: this.authUsername })
          .height(44)
          .borderRadius(12)
          .backgroundColor($r('app.color.card_surface_subtle'))
          .onChange((val: string) => {
            this.authUsername = val;
          })
        TextInput({ placeholder: '密码', text: this.authPassword })
          .type(InputType.Password)
          .height(44)
          .borderRadius(12)
          .backgroundColor($r('app.color.card_surface_subtle'))
          .onChange((val: string) => {
            this.authPassword = val;
          })
      } else if (this.authType === 'bearer') {
        TextInput({ placeholder: 'Bearer Token', text: this.authToken })
          .height(44)
          .borderRadius(12)
          .backgroundColor($r('app.color.card_surface_subtle'))
          .onChange((val: string) => {
            this.authToken = val;
          })
      }
    }
    .width('100%')
    .padding(16)
    .backgroundColor($r('app.color.card_background'))
    .borderRadius(20)
  }

  @Builder
  advancedSubPage() {
    Column({ space: 14 }) {
      Column({ space: 10 }) {
        Text('响应展示')
          .fontSize(14)
          .fontColor($r('app.color.text_secondary'))
          .width('100%')
        Row({ space: 8 }) {
          ForEach(['sheet', 'toast', 'silent'] as ResponseDisplayMode[], (rm: ResponseDisplayMode) => {
            Button(rm === 'sheet' ? '结果弹窗' : rm === 'toast' ? '轻提示' : '静默')
              .type(ButtonType.Capsule)
              .height(32)
              .fontSize(12)
              .layoutWeight(1)
              .backgroundColor(
                this.responseMode === rm ? $r('app.color.brand_primary') : $r('app.color.card_surface_subtle')
              )
              .fontColor(this.responseMode === rm ? Color.White : $r('app.color.text_primary'))
              .onClick(() => {
                this.responseMode = rm;
              })
          }, (rm: ResponseDisplayMode) => rm)
        }
        .width('100%')
      }
      .width('100%')
      .padding(16)
      .backgroundColor($r('app.color.card_background'))
      .borderRadius(20)

      Column({ space: 12 }) {
        TextInput({ placeholder: '备注（可选）', text: this.description })
          .height(42)
          .fontSize(14)
          .borderRadius(12)
          .backgroundColor($r('app.color.card_surface_subtle'))
          .onChange((val: string) => {
            this.description = val;
          })

        Row() {
          Text('超时时间（秒）')
            .fontSize(14)
            .fontColor($r('app.color.text_primary'))
            .layoutWeight(1)
          TextInput({ text: this.timeoutSec })
            .type(InputType.Number)
            .width(80)
            .height(36)
            .textAlign(TextAlign.Center)
            .borderRadius(10)
            .backgroundColor($r('app.color.card_surface_subtle'))
            .onChange((val: string) => {
              this.timeoutSec = val;
            })
        }
        .width('100%')

        Row() {
          Text('跟随重定向')
            .fontSize(14)
            .fontColor($r('app.color.text_primary'))
            .layoutWeight(1)
          Toggle({ type: ToggleType.Switch, isOn: this.followRedirects })
            .onChange((isOn: boolean) => {
              this.followRedirects = isOn;
            })
        }
        .width('100%')
      }
      .width('100%')
      .padding(16)
      .backgroundColor($r('app.color.card_background'))
      .borderRadius(20)
    }
  }

  build() {
    Column() {
      // 顶部导航栏（不与系统叉号冲突）
      Row() {
        if (this.subPage === 'main') {
          Button('取消')
            .type(ButtonType.Normal)
            .backgroundColor(Color.Transparent)
            .fontColor($r('app.color.text_secondary'))
            .fontSize(15)
            .onClick(() => {
              this.onCancel();
            })
        } else {
          Button('< 返回')
            .type(ButtonType.Normal)
            .backgroundColor(Color.Transparent)
            .fontColor($r('app.color.brand_primary'))
            .fontSize(15)
            .onClick(() => {
              this.subPage = 'main';
            })
        }

        Text(this.getSubPageTitle())
          .fontSize(17)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
          .layoutWeight(1)
          .textAlign(TextAlign.Center)

        if (this.subPage === 'main') {
          Button('保存')
            .type(ButtonType.Capsule)
            .height(34)
            .fontSize(14)
            .backgroundColor($r('app.color.brand_primary'))
            .fontColor(Color.White)
            .onClick(() => {
              this.handleSave();
            })
        } else {
          Button('完成')
            .type(ButtonType.Capsule)
            .height(34)
            .fontSize(14)
            .backgroundColor($r('app.color.brand_primary_soft'))
            .fontColor($r('app.color.brand_primary'))
            .onClick(() => {
              this.subPage = 'main';
            })
        }
      }
      .width('100%')
      .padding({ left: 12, right: 16, top: 14, bottom: 10 })

      Scroll() {
        Column() {
          if (this.subPage === 'main') {
            this.mainFormContent()
          } else if (this.subPage === 'appearance') {
            this.appearanceSubPage()
          } else if (this.subPage === 'headers_query') {
            this.headersQuerySubPage()
          } else if (this.subPage === 'body') {
            this.bodySubPage()
          } else if (this.subPage === 'auth') {
            this.authSubPage()
          } else if (this.subPage === 'advanced') {
            this.advancedSubPage()
          }
        }
        .padding({ left: 16, right: 16, top: 6, bottom: 32 })
      }
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.page_background'))
  }
}
