import {
  CategoryModel,
  ShortcutModel,
  createEmptyShortcut,
  getMethodColor
} from '../data/model/ShortcutModels';
import { CurlConverter } from '../core/network/CurlConverter';
import { AppStore } from '../viewmodel/AppStore';
import { EditorView } from './EditorView';
import { HistoryTab } from './HistoryTab';
import { SettingsTab } from './SettingsTab';
import { ResponseSheet } from '../components/ResponseSheet';
import { ShortcutIcon } from '../components/ShortcutIcon';

@Entry
@ComponentV2
struct Index {
  @Local store: AppStore = AppStore.getInstance();
  @Local sheetOpen: boolean = false;
  @Local sheetKind: string = '';
  @Local curlInputText: string = '';
  @Local newCategoryName: string = '';
  @Local editingCategoryId: string = '';

  @Monitor('store.sheetRevision')
  onStoreSheetChanged(): void {
    if (this.store.showEditorSheet) {
      this.store.showEditorSheet = false;
      this.openSheet('editor');
    } else if (this.store.showResponseSheet) {
      this.store.showResponseSheet = false;
      this.openSheet('response');
    } else if (this.store.showCurlImportSheet) {
      this.store.showCurlImportSheet = false;
      this.openSheet('curl');
    }
  }

  aboutToAppear(): void {
    this.store.refreshAll();
  }

  onPageShow(): void {
    this.store.refreshAll();
  }

  private openSheet(kind: string): void {
    this.sheetKind = kind;
    this.sheetOpen = true;
  }

  private closeSheet(): void {
    this.sheetOpen = false;
  }

  private openCreateShortcut(): void {
    const defaultCat = this.store.selectedCategoryId !== 'ALL'
      ? this.store.selectedCategoryId
      : '';
    this.store.editingShortcut = createEmptyShortcut(defaultCat);
    this.openSheet('editor');
  }

  private openCreateCategory(): void {
    this.editingCategoryId = '';
    this.newCategoryName = '';
    this.openSheet('category');
  }

  private openRenameCategory(cat: CategoryModel): void {
    this.editingCategoryId = cat.id;
    this.newCategoryName = cat.name;
    this.openSheet('category');
  }

  @Builder
  categoryContextMenu(cat: CategoryModel) {
    Menu() {
      MenuItem({ content: '重命名' })
        .onClick(() => {
          this.openRenameCategory(cat);
        })
      MenuItem({ content: '删除分组' })
        .contentFontColor($r('app.color.status_error'))
        .onClick(() => {
          this.store.deleteCategory(cat.id);
        })
    }
  }

  private openEditShortcut(sc: ShortcutModel): void {
    this.store.editingShortcut = sc;
    this.openSheet('editor');
  }

  private handleCurlParse(): void {
    const raw = this.curlInputText.trim();
    if (raw.length === 0) {
      this.store.showToast('请粘贴 cURL');
      return;
    }
    const parsed = this.store.importFromCurl(raw);
    this.curlInputText = '';
    this.store.editingShortcut = parsed;
    this.sheetKind = 'editor';
  }

  @Builder
  shortcutContextMenu(sc: ShortcutModel) {
    Menu() {
      MenuItem({ content: '执行' })
        .onClick(() => {
          this.store.triggerShortcut(sc, 'app');
        })
      MenuItem({ content: '编辑' })
        .onClick(() => {
          this.openEditShortcut(sc);
        })
      MenuItem({ content: '复制 cURL' })
        .onClick(() => {
          const curl = CurlConverter.toCurl(sc);
          this.store.copyText(curl, '已复制 cURL');
        })
      MenuItem({ content: '删除' })
        .contentFontColor($r('app.color.status_error'))
        .onClick(() => {
          this.store.deleteShortcut(sc.id);
        })
    }
  }

  @Builder
  shortcutGridCard(sc: ShortcutModel) {
    Column({ space: 10 }) {
      Row() {
        ShortcutIcon({
          iconValue: sc.iconSymbol,
          bgColor: sc.iconColor,
          badgeSize: 42,
          isLoading: this.store.runningShortcutId === sc.id
        })

        Blank()

        Text(sc.method)
          .fontSize(10)
          .fontWeight(FontWeight.Bold)
          .fontColor(getMethodColor(sc.method))
          .backgroundColor($r('app.color.card_surface_subtle'))
          .padding({ left: 7, right: 7, top: 3, bottom: 3 })
          .borderRadius(8)
      }
      .width('100%')

      Column({ space: 4 }) {
        Text(sc.name)
          .fontSize(15)
          .lineHeight(20)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.text_primary'))
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .wordBreak(WordBreak.BREAK_ALL)
        Text(sc.description || sc.url)
          .fontSize(11)
          .fontColor($r('app.color.text_secondary'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      Row({ space: 6 }) {
        if (sc.lastStatusCode > 0) {
          Circle()
            .width(6)
            .height(6)
            .fill(sc.lastStatusCode >= 200 && sc.lastStatusCode < 400
              ? $r('app.color.status_success')
              : $r('app.color.status_error'))
          Text(`${sc.lastStatusCode}`)
            .fontSize(10)
            .fontColor($r('app.color.text_tertiary'))
        }
        Blank()
        SymbolGlyph($r('sys.symbol.square_and_pencil'))
          .fontSize(16)
          .fontColor([$r('app.color.text_tertiary')])
          .onClick(() => {
            this.openEditShortcut(sc);
          })
      }
      .width('100%')
    }
    .width('100%')
    .padding(14)
    .backgroundColor($r('app.color.card_background'))
    .borderRadius(20)
    .onClick(() => {
      this.store.triggerShortcut(sc, 'app');
    })
    .bindContextMenu(this.shortcutContextMenu(sc), ResponseType.LongPress)
  }

  @Builder
  shortcutListCard(sc: ShortcutModel) {
    Row({ space: 12 }) {
      ShortcutIcon({
        iconValue: sc.iconSymbol,
        bgColor: sc.iconColor,
        badgeSize: 42,
        isLoading: this.store.runningShortcutId === sc.id
      })

      Column({ space: 3 }) {
        Row({ space: 6 }) {
          Text(sc.name)
            .fontSize(15)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('app.color.text_primary'))
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          Text(sc.method)
            .fontSize(10)
            .fontWeight(FontWeight.Bold)
            .fontColor(getMethodColor(sc.method))
            .backgroundColor($r('app.color.card_surface_subtle'))
            .padding({ left: 6, right: 6, top: 2, bottom: 2 })
            .borderRadius(6)
        }
        Text(sc.url)
          .fontSize(12)
          .fontColor($r('app.color.text_secondary'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      if (sc.lastStatusCode > 0) {
        Text(`${sc.lastStatusCode}`)
          .fontSize(12)
          .fontWeight(FontWeight.Bold)
          .fontColor(sc.lastStatusCode >= 200 && sc.lastStatusCode < 400
            ? $r('app.color.status_success')
            : $r('app.color.status_error'))
      }
    }
    .width('100%')
    .padding(14)
    .backgroundColor($r('app.color.card_background'))
    .borderRadius(18)
    .onClick(() => {
      this.store.triggerShortcut(sc, 'app');
    })
    .bindContextMenu(this.shortcutContextMenu(sc), ResponseType.LongPress)
  }

  @Builder
  homeTabContent() {
    Stack({ alignContent: Alignment.BottomEnd }) {
      Column({ space: 12 }) {
        // 顶栏标题与布局切换（统一 56vp 高度）
        Row({ space: 10 }) {
          Text('轻触')
            .fontSize(24)
            .fontWeight(FontWeight.Bold)
            .fontColor($r('app.color.text_primary'))
            .layoutWeight(1)

          Button({ type: ButtonType.Circle }) {
            SymbolGlyph($r('sys.symbol.doc_text'))
              .fontSize(18)
              .fontColor([$r('app.color.text_primary')])
          }
          .width(38)
          .height(38)
          .backgroundColor($r('app.color.card_background'))
          .onClick(() => {
            this.openSheet('curl');
          })

          Button({ type: ButtonType.Circle }) {
            SymbolGlyph(this.store.isGridLayout ? $r('sys.symbol.list_bullet') : $r('sys.symbol.square_grid_2x2'))
              .fontSize(18)
              .fontColor([$r('app.color.text_primary')])
          }
          .width(38)
          .height(38)
          .backgroundColor($r('app.color.card_background'))
          .onClick(() => {
            this.store.isGridLayout = !this.store.isGridLayout;
          })
        }
        .width('100%')
        .height(56)
        .alignItems(VerticalAlign.Center)
        .padding({ left: 16, right: 16 })

        // 搜索框
        Search({ placeholder: '搜索...', value: this.store.searchText })
          .height(40)
          .margin({ left: 16, right: 16 })
          .backgroundColor($r('app.color.card_background'))
          .onChange((val: string) => {
            this.store.searchText = val;
          })

        // 分类胶囊栏
        Scroll() {
          Row({ space: 8 }) {
            Button('全部')
              .type(ButtonType.Capsule)
              .height(32)
              .fontSize(13)
              .backgroundColor(
                this.store.selectedCategoryId === 'ALL'
                  ? $r('app.color.brand_primary')
                  : $r('app.color.card_background')
              )
              .fontColor(
                this.store.selectedCategoryId === 'ALL'
                  ? Color.White
                  : $r('app.color.text_primary')
              )
              .onClick(() => {
                this.store.selectedCategoryId = 'ALL';
              })

            ForEach(this.store.categories, (cat: CategoryModel) => {
              Button(cat.name)
                .type(ButtonType.Capsule)
                .height(32)
                .fontSize(13)
                .backgroundColor(
                  this.store.selectedCategoryId === cat.id
                    ? $r('app.color.brand_primary')
                    : $r('app.color.card_background')
                )
                .fontColor(
                  this.store.selectedCategoryId === cat.id
                    ? Color.White
                    : $r('app.color.text_primary')
                )
                .onClick(() => {
                  this.store.selectedCategoryId = cat.id;
                })
                .bindContextMenu(this.categoryContextMenu(cat), ResponseType.LongPress)
            }, (cat: CategoryModel) => `${cat.id}_${cat.name}`)

            Button('+ 分组')
              .type(ButtonType.Capsule)
              .height(32)
              .fontSize(12)
              .backgroundColor($r('app.color.brand_primary_soft'))
              .fontColor($r('app.color.brand_primary'))
              .onClick(() => {
                this.openCreateCategory();
              })
          }
          .padding({ left: 16, right: 16 })
        }
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
        .width('100%')

        // 快捷方式宫格 / 列表
        if (this.store.getFilteredShortcuts().length === 0) {
          Column({ space: 12 }) {
            SymbolGlyph($r('sys.symbol.bolt_fill'))
              .fontSize(44)
              .fontColor([$r('app.color.text_tertiary')])
            Button('新建快捷方式')
              .type(ButtonType.Capsule)
              .height(38)
              .backgroundColor($r('app.color.brand_primary'))
              .fontColor(Color.White)
              .onClick(() => {
                this.openCreateShortcut();
              })
          }
          .width('100%')
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
        } else if (this.store.isGridLayout) {
          Grid() {
            ForEach(this.store.getFilteredShortcuts(), (sc: ShortcutModel) => {
              GridItem() {
                this.shortcutGridCard(sc)
              }
            }, (sc: ShortcutModel) => `${sc.id}_${sc.updatedAt}_${sc.lastStatusCode}`)
          }
          .columnsTemplate('1fr 1fr')
          .columnsGap(12)
          .rowsGap(12)
          .padding({ left: 16, right: 16, bottom: 84 })
          .layoutWeight(1)
          .width('100%')
        } else {
          List({ space: 10 }) {
            ForEach(this.store.getFilteredShortcuts(), (sc: ShortcutModel) => {
              ListItem() {
                this.shortcutListCard(sc)
              }
            }, (sc: ShortcutModel) => `${sc.id}_${sc.updatedAt}_${sc.lastStatusCode}`)
          }
          .padding({ left: 16, right: 16, bottom: 84 })
          .layoutWeight(1)
          .width('100%')
        }
      }
      .width('100%')
      .height('100%')
      .backgroundColor($r('app.color.page_background'))

      // 右下角新建悬浮按钮
      Button({ type: ButtonType.Circle }) {
        SymbolGlyph($r('sys.symbol.plus'))
          .fontSize(26)
          .fontColor([Color.White])
      }
      .width(56)
      .height(56)
      .backgroundColor($r('app.color.brand_primary'))
      .shadow({ radius: 16, color: '#330A59F7', offsetY: 6 })
      .margin({ right: 20, bottom: 20 })
      .onClick(() => {
        this.openCreateShortcut();
      })
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  unifiedMainSheet() {
    if (this.sheetKind === 'editor' && this.store.editingShortcut !== null) {
      EditorView({
        initialShortcut: this.store.editingShortcut,
        categories: this.store.categories,
        variables: this.store.variables,
        onSave: (sc: ShortcutModel) => {
          this.store.saveShortcut(sc);
          this.closeSheet();
          this.store.showToast('已保存');
        },
        onCancel: () => {
          this.closeSheet();
        }
      })
    } else if (this.sheetKind === 'response' && this.store.activeResponse !== null) {
      ResponseSheet({
        result: this.store.activeResponse,
        onCopy: (text: string) => {
          this.store.copyText(text, '已复制');
        },
        onClose: () => {
          this.closeSheet();
        }
      })
    } else if (this.sheetKind === 'curl') {
      Column({ space: 14 }) {
        Text('从 cURL 导入')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
          .width('100%')

        TextArea({
          placeholder: 'curl -X POST https://example.com/api ...',
          text: this.curlInputText
        })
          .height(160)
          .fontSize(13)
          .fontFamily('monospace')
          .borderRadius(14)
          .backgroundColor($r('app.color.card_surface_subtle'))
          .onChange((val: string) => {
            this.curlInputText = val;
          })

        Row({ space: 12 }) {
          Button('取消')
            .type(ButtonType.Capsule)
            .layoutWeight(1)
            .height(44)
            .backgroundColor($r('app.color.card_surface_subtle'))
            .fontColor($r('app.color.text_primary'))
            .onClick(() => {
              this.closeSheet();
            })
          Button('解析')
            .type(ButtonType.Capsule)
            .layoutWeight(1)
            .height(44)
            .backgroundColor($r('app.color.brand_primary'))
            .fontColor(Color.White)
            .onClick(() => {
              this.handleCurlParse();
            })
        }
        .width('100%')
      }
      .width('100%')
      .padding(16)
      .backgroundColor($r('app.color.card_background'))
    } else if (this.sheetKind === 'category') {
      Column({ space: 14 }) {
        Text(this.editingCategoryId.length > 0 ? '重命名分组' : '新建分组')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
          .width('100%')

        TextInput({ placeholder: '分组名称', text: this.newCategoryName })
          .height(44)
          .borderRadius(12)
          .backgroundColor($r('app.color.card_surface_subtle'))
          .onChange((val: string) => {
            this.newCategoryName = val;
          })

        Row({ space: 12 }) {
          Button('取消')
            .type(ButtonType.Capsule)
            .layoutWeight(1)
            .height(44)
            .backgroundColor($r('app.color.card_surface_subtle'))
            .fontColor($r('app.color.text_primary'))
            .onClick(() => {
              this.closeSheet();
            })
          Button(this.editingCategoryId.length > 0 ? '保存' : '创建')
            .type(ButtonType.Capsule)
            .layoutWeight(1)
            .height(44)
            .backgroundColor($r('app.color.brand_primary'))
            .fontColor(Color.White)
            .onClick(() => {
              if (this.editingCategoryId.length > 0) {
                this.store.renameCategory(this.editingCategoryId, this.newCategoryName);
              } else {
                this.store.addCategory(this.newCategoryName);
              }
              this.closeSheet();
            })
        }
        .width('100%')
      }
      .width('100%')
      .padding(16)
      .backgroundColor($r('app.color.card_background'))
    }
  }

  @Builder
  tabBarItem(index: number, title: string, symbolName: string) {
    Column({ space: 3 }) {
      SymbolGlyph($r(symbolName))
        .fontSize(22)
        .fontColor([this.store.activeTabIndex === index ? $r('app.color.brand_primary') : $r('app.color.text_secondary')])
      Text(title)
        .fontSize(10)
        .fontWeight(this.store.activeTabIndex === index ? FontWeight.Medium : FontWeight.Normal)
        .fontColor(this.store.activeTabIndex === index ? $r('app.color.brand_primary') : $r('app.color.text_secondary'))
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }

  build() {
    Column() {
      Tabs({ barPosition: BarPosition.End, index: this.store.activeTabIndex }) {
        TabContent() {
          this.homeTabContent()
        }
        .tabBar(this.tabBarItem(0, '快捷方式', 'sys.symbol.bolt_fill'))

        TabContent() {
          HistoryTab({ store: this.store })
        }
        .tabBar(this.tabBarItem(1, '历史', 'sys.symbol.clock'))

        TabContent() {
          SettingsTab({
            store: this.store,
            onOpenCurlImport: () => {
              this.openSheet('curl');
            }
          })
        }
        .tabBar(this.tabBarItem(2, '设置', 'sys.symbol.gearshape_fill'))
      }
      .barHeight(56)
      .barBackgroundColor($r('app.color.card_background'))
      .onChange((idx: number) => {
        this.store.activeTabIndex = idx;
        this.store.refreshAll();
      })
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.page_background'))
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
    .bindSheet($$this.sheetOpen, this.unifiedMainSheet(), {
      height: (this.sheetKind === 'editor' || this.sheetKind === 'response') ? SheetSize.LARGE : SheetSize.FIT_CONTENT,
      dragBar: true,
      showClose: false,
      backgroundColor: this.sheetKind === 'editor' ? $r('app.color.page_background') : $r('app.color.card_background'),
      onDisappear: () => {
        this.sheetOpen = false;
      }
    })
  }
}
