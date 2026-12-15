# 工时记（GongShiJi）

仿「极简记工时」的工时记账 App。包含两个版本，共用同一套功能和数据格式：

- **网页版（PWA）**：iPhone Safari 打开链接 → 分享 → 添加到主屏幕，桌面出现图标，点开像 App。数据存手机本地。免费、不用证书、不会掉签。**推荐先用这个。**
- **iOS 原生版（SwiftUI）**：真正的 IPA，需要云端打包 + 全能签等签名工具安装。源码和自动打包配置都已放好。

---

## 一、网页版 PWA（最快能用上）

网页版文件就在 `docs/` 目录里：

```
docs/index.html              整个 App（单文件，无外部依赖）
docs/manifest.webmanifest    PWA 清单（名称、图标、全屏启动）
docs/sw.js                   离线缓存
docs/apple-touch-icon.png    主屏幕图标
docs/icon-192.png / icon-512.png
```

### 怎么得到一个手机能打开的公网链接（GitHub Pages，免费）

你电脑是 Windows、手机是 iPhone，最省事的办法是用 GitHub 免费托管：

1. 打开 https://github.com 注册并登录（免费，邮箱就能注册）。
2. 点右上角 **+** → **New repository**，仓库名填 `workhours`，其他默认，点 **Create repository**。
3. 进入新建的仓库，点 **Add file → Upload files**，把本目录里这些东西拖进去，然后点 **Commit changes**：
   - `project.yml`
   - `GongShiJi` 文件夹
   - `docs` 文件夹
   - `.github` 文件夹
   - `README.md`
4. 仓库页顶部 **Settings → Pages**：
   - Source 选 **Deploy from a branch**
   - Branch 选 `main`，文件夹选 **/docs**，点 **Save**
5. 等 1–2 分钟，刷新页面，顶部会出现链接，类似：
   `https://你的用户名.github.io/workhours/`
6. iPhone 用 **Safari** 打开这个链接 → 点底部 **分享** 按钮 → **添加到主屏幕** → 添加。桌面上就有「工时记」图标了。
7. 首次打开后，点「薪水」→「添加薪水」把不同公司/岗位的时薪加进去；以后每天在首页点「工时打卡」并选薪水即可。

> 注意：用 Safari 的「添加到主屏幕」；不要用微信/QQ 内置浏览器打开。
> 数据保存在 Safari 这个网址的本地存储里：换网址、清空 Safari 缓存、删掉主屏幕图标可能丢数据。请定期在「我的 → 导出备份文件」备份 JSON。

---

## 二、iOS 原生版（IPA）

### 代码结构

```
project.yml                   XcodeGen 配置（生成 Xcode 工程）
GongShiJi/
  GongShiJiApp.swift          App 入口 + 底部五个 Tab
  Models.swift                数据模型
  WorkStore.swift             本地存储与统计
  DateUtil.swift              日期 / 农历 / 节气
  Theme.swift                 颜色与数字格式
  HomeView.swift              首页 + 三个弹窗
  OtherViews.swift            统计 / 薪水 / 补扣 / 我的
  Assets.xcassets             App 图标与主题色
.github/workflows/build-ipa.yml   云端生成未签名 IPA
```

### 云端打包出 IPA（不用 Mac）

1. 按上面 PWA 步骤把整个目录上传到 GitHub 仓库。
2. 打开仓库的 **Actions** 页 → 选 `Build unsigned IPA` → **Run workflow**。
3. 约 3–5 分钟，在该次运行页面底部 **Artifacts** 下载 `GongShiJi-unsigned-ipa.zip`，解压得到 `GongShiJi-unsigned.ipa`。

### 用全能签安装

1. iPhone 上安装全能签，购买/导入证书（或用自己 Apple ID 签名）。
2. 把 `GongShiJi-unsigned.ipa` 传到手机并在全能签里导入。
3. 选中 IPA → 签名 → 安装。
4. 首次打开若提示未受信任：设置 → 通用 → VPN与设备管理 → 信任证书。
5. 用开发证书签名时，iOS 16+ 可能需要在 设置 → 隐私与安全性 → 开发者模式 打开并重启。

注意：
- 企业/共享证书可能掉签，App 会打不开，重新签名安装即可；**若安装时被要求删除旧 App，本地数据会一起没**，所以先导出备份。
- 共享证书通常要提供设备 UDID；不要把 Apple ID 密码交给第三方。
- 免费方式：用自己 Apple ID 签名（全能签/爱思助手），7 天有效，到期重签。

### 有 Mac 的话

```bash
brew install xcodegen
cd workhours-ios
xcodegen generate
open GongShiJi.xcodeproj
```

连接 iPhone，选 Team（免费 Apple ID 也可以），Run。

---

## 计薪规则（v1.1 起）

- **不区分正班/加班，也不用综合计薪**：时薪统一按“每小时多少钱”算。
- **可以添加多份薪水**（不同公司/岗位分别设名称和时薪）：
  - 「薪水」页或「我的」→「薪水管理」→「添加薪水」，填名称和时薪（如 A公司 20 元/时、B公司 30 元/时）。
  - 打卡时可以**选择这次算哪份薪水**（默认记住上一次选的）。
  - 首页顶部显示所有薪水的合计；「薪水」页按月显示**每家公司各自的工时和收入**以及全部合计；「统计」页也有“按薪水”明细。
  - 每份薪水可以改名称/时薪（改完后它已记录的工时按新时薪重算）、隐藏、删除（有工时记录的不能删，可隐藏）。
- **补贴/扣款**不绑定薪水，按天记，计入当月总收入。
- 首次打开新版本会**自动迁移**旧数据：之前那一个时薪会变成「默认薪水」，旧记录自动归到它下面。

## 功能清单

- 月历：公历、农历、节气；已打卡/请假/补扣小圆点
- 汇总：总工时 / 工时收入 / 补贴+扣款 / 总收入
- 工时打卡：选择薪水、直接填小时（4/8/10/12h 快捷）或按开始-结束时间自动算，可扣休息分钟
- 快捷打卡：自定义常用班次，一键打卡（也会用当前选的薪水）
- 补贴 / 扣款 / 请假 / 休息（按天）
- 设置已结算（按月）
- 统计：出勤天数、总工时、日均工时、总收入，按薪水明细，近 6 个月柱状对比
- 薪水：按月看每份薪水的工时与收入、添加/修改薪水
- 补扣：所有补贴/扣款按月分组
- 我的：薪水管理、默认休息分钟、快捷班次、导出/导入 JSON、清空数据

## 改名字/改 Bundle ID

- 显示名：`project.yml` 里 `CFBundleDisplayName: 工时记`（网页版改 `docs/index.html` 的 `<title>` 和 `manifest.webmanifest` 的 `name`）
- 包名：`PRODUCT_BUNDLE_IDENTIFIER: com.gongshiji.app`（改了等于新 App，旧数据不通用）
- 新装默认有一份「默认薪水」20 元/时，可在「薪水」或「我的」里改
