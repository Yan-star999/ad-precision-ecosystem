# ADPULSE 智投 · 多站点广告精准投放生态圈

> JavaWeb 课程设计项目 · **Maven + Tomcat 10.1 + WAR + MySQL**  
> 五个独立站点 · 五个独立数据库 · 一条完整的「电商浏览 → 兴趣档案 → 媒体请求 → 精准广告 → 曝光点击 → 计费结算」闭环

![ADPULSE 平台门户](docs/screenshots/01-platform-landing.jpg)

---

## 1. 项目简介

ADPULSE 智投模拟了一个多站点精准广告生态：

- **星选商城**（电商网站）是广告平台的电商会员，商家管理商品并创建广告（素材、预算）提交平台审核；商城用户每次打开商品详情，商城都会通过签名 API 把浏览行为实时上报广告平台。
- **ADPULSE 广告平台**构建用户兴趣档案。当媒体网站带着访客标识（`uid`）请求广告时，平台只召回与该访客兴趣分类一致、审核通过且处于在投状态的广告。
- **晨星新闻、闪光微博、映界视频**是三个不同类型的独立媒体网站，分别提供顶部通栏、文章侧栏、信息流原生广告、视频前贴片等广告位。媒体回传曝光与点击后，平台按 CPM / CPC 计费，并按媒体会员分成比例生成结算单。
- 平台账号分三种角色：**系统管理员、广告投放商、广告位提供者**。广告投放商账号绑定电商商家，广告位提供者账号绑定媒体会员。
- **不共享数据库**：五个站点各自一个 MySQL 库、一个 WAR、一份配置、一套登录会话；站点之间只通过带 HMAC-SHA256 签名的 HTTP 接口通信。

### 五站点一览

| 站点 | 类型 | Maven 模块 | WAR / 上下文 | 独立数据库 |
| --- | --- | --- | --- | --- |
| ADPULSE 智投 | 广告平台 | `ad-platform` | `ad-platform.war` / `/ad-platform` | `adcloud_platform` |
| 星选商城 | 电商网站（电商会员） | `ecommerce-site` | `ecommerce.war` / `/ecommerce` | `adcloud_ecommerce` |
| 晨星新闻 | 新闻媒体（媒体会员） | `news-site` | `news-site.war` / `/news-site` | `adcloud_news` |
| 闪光微博 | 图文信息流媒体（媒体会员） | `feed-site` | `feed-site.war` / `/feed-site` | `adcloud_feed` |
| 映界视频 | 短视频媒体（媒体会员） | `video-site` | `video-site.war` / `/video-site` | `adcloud_video` |

> `common` 模块只是一个不包含任何业务数据的工具 JAR（JDBC 配置读取、密码哈希、HTML 转义、开放 API 签名客户端、媒体广告请求公共流程）。它不连接任何共享数据库，也不保存业务表单。

---

## 2. 核心功能

### 2.1 广告平台

**系统管理员**

- 数据总览：会员数、待审核广告、在投广告、今日曝光/点击、广告消耗、媒体待结算收入、近 7 日趋势。
- 广告审核：查看电商网站提交或投放商在平台创建的广告素材、落地页、预算与出价，通过或驳回（驳回必须填写原因）。
- 会员管理：电商与媒体会员的启用/停用、名称、域名、联系人、媒体分成比例、API 凭据（新建会员自动生成 API Key / Secret）。
- 平台账号：创建、编辑、启停管理员、广告投放商、广告位提供者账号，维护投放商的商家归属与提供者的媒体归属。
- 用户兴趣档案：查看档案列表、搜索访客，维护分类权重、增删分类、按历史行为重建档案，查看行为明细。
- 结算中心：按媒体查看待结算流水、生成结算单、查看历史结算单和最近计费流水。

**广告投放商（属于电商商家）**

- 投放概览、广告列表、广告详情，按状态/关键词筛选。
- 审核通过后启动投放、暂停投放、追加预算、被驳回后修改素材并重新提交审核。
- 在平台直接新建广告并提交审核。
- 查询曝光、点击、CTR、消耗、预算使用情况与近 7 日趋势。

**广告位提供者（属于媒体网站）**

- 查看本媒体会员的广告位、请求量、曝光量、点击量、媒体收入与待结算收入。
- 新增/编辑广告位，控制广告位启停。
- 按日期范围查看按广告位、按广告的投放与收入报表。
- 查看结算单与计费流水（只读，由管理员生成结算单）。

### 2.2 电商网站

- 首页、分类筛选、关键词搜索、商品详情、相关商品推荐。
- 游客 Cookie 身份与用户账号身份；用户登录后使用固定的 `passport_key` 作为跨站访客标识。
- **实时行为上报**：每次访问商品详情页都会调用 `POST /api/v1/behavior`（类型 `VIEW`），并在商城自己的 `behavior_log` 记录上报结果；广告平台不可用时页面仍然可浏览，并保留失败记录。
- 顶部显眼位置提供「去媒体看看我的专属广告」入口，自动带上当前访客标识，并支持一键打开三个媒体站。
- 商家中心：商品新增/编辑/上下架，选择在售商品创建广告素材与预算，提交广告平台审核。
- 商家广告页通过平台状态接口刷新审核/投放状态；在本地表中保存自己提交过的广告记录。
- 商家中心提供广告平台投放商工作台入口（同一商家账号与密码可登录平台）。

### 2.3 媒体网站

- **晨星新闻**：新闻首页、分类筛选、文章详情、热门阅读；首页顶部通栏 + 首页/文章侧边栏广告位。
- **闪光微博**：图文信息流、热搜榜、推荐/最新/热门排序；在信息流中插入原生广告卡片。
- **映界视频**：深色短视频首页、播放器区域前贴片广告、热播榜、竖版视频卡片。
- 每个媒体站都有独立的 `currentUid` 访客身份条：
  - 从电商预览链接带来的 `?uid=` 或手工输入、或本地 Cookie 中的访客标识。
  - 媒体请求广告时把该标识传给广告平台。
- 广告进入视口后，浏览器调用媒体站 `/api/ad/impression`，由媒体服务端再调用平台曝光接口；点击广告经过媒体站 `/go`，媒体服务端调用平台点击接口并跳转到平台返回的落地页。
- 媒体站自己保存 `ad_request_log` 与 `ad_event_log`，用于本地排障；不保存电商浏览行为，也不访问广告平台数据库。

### 2.4 广告平台和站点间的数据流

```text
                       ┌───────────────────────────────────────┐
                       │          ADPULSE 广告平台              │
                       │  会员 / 广告位 / 广告与素材 / 审核       │
                       │  用户行为 / 兴趣档案 / 请求 / 计费 / 结算  │
                       │  adcloud_platform（独立数据库）          │
                       └───────▲───────────────────┬───────────┘
        行为上报、广告提交、状态查询 │                   │ 广告召回、曝光/点击回传
        签名 API：EC_STARMALL    │                   │ 签名 API：MEDIA_MORNING / FLASH / SCREEN
                                  │                   │
   ┌──────────────────────┐       │        ┌──────────┴────────────────────────────┐
   │ 星选商城 ecommerce    │───────┘        │ 晨星新闻 news-site                      │
   │ adcloud_ecommerce    │                │ 闪光微博 feed-site                      │
   └──────────────────────┘                │ 映界视频 video-site                     │
                                           │ 各自 adcloud_* 独立数据库、独立运行日志   │
                                           └────────────────────────────────────────┘
```

- 电商站不知道广告平台如何计算兴趣；平台也不知道广告位页面长什么样。
- 媒体站不将访客的电商浏览记录写入自己的数据库；它只转交访客标识并渲染平台返回的广告。
- 平台账号的「归属会员」决定数据范围：投放商只能看自己商家的广告，广告位提供者只能看自己媒体的广告位、流量与结算数据。

### 2.5 界面预览

| 平台首页 / 生态视觉 | 系统管理员数据总览 |
| --- | --- |
| ![平台首页](docs/screenshots/01-platform-landing.jpg) | ![管理员总览](docs/screenshots/02-admin-dashboard.jpg) |

| 电商网站星选商城 | 商家创建广告并提交审核 |
| --- | --- |
| ![星选商城](docs/screenshots/03-mall-home.jpg) | ![商家广告投放](docs/screenshots/04-merchant-ad-submission.jpg) |

| 晨星新闻 · 精准广告 | 闪光微博 · 信息流广告 |
| --- | --- |
| ![晨星新闻](docs/screenshots/05-news-precision-ad.jpg) | ![闪光微博](docs/screenshots/06-feed-precision-ad.jpg) |

| 映界视频 · 前贴片广告 |  |
| --- | --- |
| ![映界视频](docs/screenshots/07-video-preroll-ad.jpg) | 页面以种子数据打造，实际运行数据会随你的浏览和投放行为实时变化。 |

---

## 3. 技术栈与运行环境

| 项目 | 选择 |
| --- | --- |
| 语言 | Java 17（`release 17`） |
| Web 容器 | Apache Tomcat 10.1.x（Jakarta Servlet 6.0 / JSP 3.1） |
| 构建 | Maven 多模块，子模块打包为 WAR |
| 数据库 | MySQL 8.0+，InnoDB，utf8mb4 |
| 数据访问 | 原生 JDBC + PreparedStatement（无跨库连接、无 ORM） |
| 视图 | JSP + 原生 CSS/JavaScript（无外部 CDN、无前端构建链） |
| JSON | Gson 2.8.5 |
| 密码 | PBKDF2-HMAC-SHA256，随机盐，120000 次迭代 |
| 站点间鉴权 | HMAC-SHA256 + 时间戳 + Nonce 防重放 |

> **不要部署到 Tomcat 9**：本项目使用 `jakarta.servlet.*` / Servlet 6.0，需要 Tomcat 10.1 及以上。  
> 已在 **JDK 25 + Tomcat 10.1.61 + MySQL 9.2** 环境完成打包与联调验证，目标字节码为 Java 17，JDK 17/21 也可正常使用。

每个站点的 `web.xml` 都显式声明了 JSP Servlet 的 `compilerSourceVM=17` 与 `compilerTargetVM=17`，并在 JSP Servlet 上额外映射了 `*.jspf`，用于支持 JSP 页面片段（片段放在 `WEB-INF` 下，不能被外部直接访问）。请保留这一段配置。

---

## 4. 目录结构

```text
ad-precision-ecosystem/
├── pom.xml                         # Maven 父工程
├── README.md
├── sql/                            # 五个独立数据库的建库/建表/演示数据
│   ├── 00_init.sql                 # 建库 + adcloud 账号授权（先执行）
│   ├── 01_ad_platform.sql
│   ├── 02_ecommerce.sql
│   ├── 03_news.sql
│   ├── 04_feed.sql
│   └── 05_video.sql
├── docs/screenshots/               # README 界面预览图
├── common/                         # 站点侧通用工具 & 平台 API 客户端（无数据库表）
├── ad-platform/                    # 广告平台 WAR
│   └── src/main/java/com/adcloud/platform/...
├── ecommerce-site/                 # 电商网站 WAR
│   └── src/main/java/com/adcloud/ecommerce/...
├── news-site/                      # 新闻媒体 WAR
├── feed-site/                      # 信息流媒体 WAR
└── video-site/                     # 视频媒体 WAR
```

WAR 包输出在各自模块的 `target/` 下：

- `ad-platform/target/ad-platform.war`
- `ecommerce-site/target/ecommerce.war`
- `news-site/target/news-site.war`
- `feed-site/target/feed-site.war`
- `video-site/target/video-site.war`

---

## 5. 快速开始

### 5.1 初始化数据库

要求 MySQL 已启动，并使用有建库、建用户、授权权限的账号（如 `root`）执行。每个 SQL 文件都包含建库语句和演示数据。

```bash
mysql -u root -p < sql/00_init.sql
mysql -u root -p < sql/01_ad_platform.sql
mysql -u root -p < sql/02_ecommerce.sql
mysql -u root -p < sql/03_news.sql
mysql -u root -p < sql/04_feed.sql
mysql -u root -p < sql/05_video.sql
```

- `00_init.sql` 会创建五个库（`adcloud_platform`、`adcloud_ecommerce`、`adcloud_news`、`adcloud_feed`、`adcloud_video`）和账号 `adcloud / adcloud123`，并向 `localhost` 与 `127.0.0.1` 授权。
- 应用默认使用 `adcloud / adcloud123`。如果该账号已存在且密码不同，请修改各站点配置文件，或用管理员账号调整该用户密码。
- 脚本按顺序在新库上执行。如需彻底重置演示环境，可以先 `DROP DATABASE` 这五个库，再重新执行 00~05。
- 每个模块的 `src/main/resources/application.properties` 中 `db.url` 指向自己的数据库；五个库之间没有跨库 SQL、跨库外键或共享表。

### 5.2 修改站点配置（部署路径/端口与默认不同时）

默认按以下本地环境配置：

- MySQL：`127.0.0.1:3306`，库账号 `adcloud / adcloud123`；
- Tomcat：`http://localhost:8080`；
- 平台上下文：`/ad-platform`。

配置文件：

| 模块 | 配置文件 | 关键配置 |
| --- | --- | --- |
| ad-platform | `ad-platform/src/main/resources/application.properties` | `db.url` |
| ecommerce-site | `ecommerce-site/src/main/resources/application.properties` | `db.url`、`platform.base-url`、`member.code/api-key/api-secret`、三个媒体站 context |
| news-site | `news-site/src/main/resources/application.properties` | `db.url`、`platform.base-url`、`member.*`、`ad.slot.top/side` |
| feed-site | `feed-site/src/main/resources/application.properties` | `db.url`、`platform.base-url`、`member.*`、`ad.slot.inline` |
| video-site | `video-site/src/main/resources/application.properties` | `db.url`、`platform.base-url`、`member.*`、`ad.slot.preroll` |

- 如果 Tomcat 不是 `localhost:8080`，或 WAR 被重命名为其他上下文名，请同步修改电商站与三个媒体站的 `platform.base-url`，以及电商站里 `media.*.context`。
- 电商站配置里的 `platform.base-url` 必须指向上面的 `/ad-platform` 上下文。
- 配置项也支持同名 JVM 系统属性或大写环境变量覆盖，例如 `DB_PASSWORD`、`DB_URL`、`PLATFORM_BASE_URL`。因为一个 Tomcat 进程同时运行多个站点，建议以各站点配置文件为主；只有在所有站点值相同的情况下才使用全局环境变量。

### 5.3 构建

在项目根目录执行：

```bash
mvn clean package -DskipTests
```

也可以不跳过测试（当前没有测试类）：

```bash
mvn clean package
```

Maven 会自动先构建 `common`，再打出五个 WAR。

> 如果不想在本地重新构建，项目包里的 `dist/` 目录已附带本版本构建好的五个 WAR，可以直接复制到 Tomcat `webapps/` 部署（配置仍为默认的 `127.0.0.1:3306` 与 `localhost:8080`）。

### 5.4 部署到 Tomcat

停止 Tomcat，将五个 WAR 复制到 `$CATALINA_HOME/webapps/`，再启动 Tomcat：

```bash
cp ad-platform/target/ad-platform.war      "$CATALINA_HOME/webapps/"
cp ecommerce-site/target/ecommerce.war    "$CATALINA_HOME/webapps/"
cp news-site/target/news-site.war         "$CATALINA_HOME/webapps/"
cp feed-site/target/feed-site.war         "$CATALINA_HOME/webapps/"
cp video-site/target/video-site.war       "$CATALINA_HOME/webapps/"
```

Windows 下对应把 `cp` 换成 `copy` 即可。**不要修改 WAR 文件名**，否则上下文路径会改变，需要同步修改配置。

启动后访问：

| 站点 | 地址 |
| --- | --- |
| 广告平台门户与登录 | http://localhost:8080/ad-platform/ |
| 星选商城 | http://localhost:8080/ecommerce/ |
| 晨星新闻 | http://localhost:8080/news-site/ |
| 闪光微博 | http://localhost:8080/feed-site/ |
| 映界视频 | http://localhost:8080/video-site/ |
| 平台健康检查 | http://localhost:8080/ad-platform/api/v1/health |

首次部署建议先打开平台首页，确认五个站点均已启动，再使用演示账号登录。浏览器如缓存旧页面，可强制刷新。

---

## 6. 演示账号

### 6.1 广告平台三类角色

登录入口：`http://localhost:8080/ad-platform/login`（可切换「管理员 / 投放商 / 媒体合作方」）。

| 角色 | 账号 | 密码 | 说明 |
| --- | --- | --- | --- |
| 系统管理员 | `admin` | `admin123` | 平台管理员 |
| 广告投放商 | `xingye` | `merchant123` | 星野数码旗舰店，商家 ID 1 |
| 广告投放商 | `shancha` | `merchant123` | 山茶集美妆旗舰店，商家 ID 2 |
| 广告投放商 | `chenxing` | `merchant123` | 晨醒咖啡官方店，商家 ID 3 |
| 广告投放商 | `zhufeng` | `merchant123` | 逐风运动旗舰店，商家 ID 4 |
| 广告位提供者 | `pub_news` | `pub123` | 晨星新闻（会员 `MEDIA_MORNING`） |
| 广告位提供者 | `pub_feed` | `pub123` | 闪光微博（会员 `MEDIA_FLASH`） |
| 广告位提供者 | `pub_video` | `pub123` | 映界视频（会员 `MEDIA_SCREEN`） |

### 6.2 电商网站

- 用户登录：`http://localhost:8080/ecommerce/login`
  - `lin / shop123`：林小满，`u_demo_lin`，预置兴趣偏数码。
  - `chen / shop123`：陈一鸣，`u_demo_chen`，预置兴趣偏美妆、食品。
  - 也可以不登录，以游客 Cookie 身份体验。
- 商家登录：`http://localhost:8080/ecommerce/merchant/login`
  - `xingye`、`shancha`、`chenxing`、`zhufeng`，密码均为 `merchant123`。
  - 每个商家的同名账号在广告平台上对应一个广告投放商账号；两边数据分别保存在各自数据库中。
- 媒体站的访客标识不需要登录：从商城商品页/首页点击「去媒体看看我的专属广告」即可携带当前 `uid`；也可以直接在媒体顶部身份条输入 `u_demo_lin`、`u_demo_chen` 或自己的游客标识。

### 6.3 会员与站点 API 凭据（种子数据）

| 会员 | 类型 | API Key | API Secret |
| --- | --- | --- | --- |
| `EC_STARMALL` | 电商 | `ak_ec_7c41a9f0d25b` | `sk_ec_3f8a1d6c9b2e7a405d1c6e8b3a9f2d74` |
| `MEDIA_MORNING` | 媒体 | `ak_news_b83e4c1a90d7` | `sk_news_6d2b9f4a1c7e3b805f9d2a6c4e8b1f73` |
| `MEDIA_FLASH` | 媒体 | `ak_flash_5e9d2f7b1c64` | `sk_flash_9a4c2e7d1f6b3a805c2e9d4f7a1b6c83` |
| `MEDIA_SCREEN` | 媒体 | `ak_video_2f8c6a1d4e9b` | `sk_video_7c3e9a2d5f1b8c406a2d9f5e1c7b3e84` |

`api_secret` 已写入各站点的 `application.properties`。管理员在「会员管理」里停用会员后，该会员的 API 调用会被拒绝；媒体或电商会员重新启用后恢复。

> 这些密码与密钥仅用于本地课程演示。正式部署前请修改演示密码，并在管理员后台重新创建/更换会员凭据，同时同步更新站点配置。

---

## 7. 演示流程

### 7.1 精准投放闭环（最快体验）

1. 打开星选商城，注册身份不是必须的：可以登录 `lin / shop123`，也可以游客身份开始。
2. 连续打开几件同一分类的商品（例如数码：星野 X1、云享耳机、星野 Watch S）。每次商品详情页顶部会出现「浏览行为已实时上报广告平台」。
3. 点击顶部「去媒体看看我的专属广告」中的「晨星新闻」或任意媒体。
   - 自动生成类似 `http://localhost:8080/news-site/?uid=u_demo_lin` 的链接。
   - 媒体页面顶部显示当前访客标识；广告位上出现带「兴趣匹配 · 数码」标签的广告。
   - 新闻站顶部通栏与侧边栏会分别请求广告，因此两个位置可能展示同一兴趣分类下的不同广告。
4. 回到商城换一个身份，例如登录 `chen / shop123`，浏览美妆商品，再打开媒体：将看到美妆广告。
5. 在媒体页面向下滚动使广告进入视口，或点击广告，即可触发后续的曝光/点击记录；点击广告会跳转到对应的商城商品详情页。

> 一个没有历史兴趣的新游客第一次浏览某分类商品后，也能立即在媒体上看到该分类的广告；如果访客没有兴趣记录或没有匹配的在投广告，媒体广告位会显示明确的空状态说明，而不是随意返回无关广告。

**种子兴趣档案**

| 访客标识 | 兴趣分类与权重 | 预置行为 |
| --- | --- | --- |
| `u_demo_lin` | 数码 8.0、运动 1.0 | 浏览手机、轻薄本、耳机，收藏手机，加购耳机，浏览跑鞋 |
| `u_demo_chen` | 美妆 6.0、食品 1.0 | 浏览/收藏/加购修护精华，浏览冷萃咖啡液 |

行为权重：`VIEW=1`、`SEARCH=0.5`、`FAVORITE=2`、`CART=3`、`PURCHASE=5`。电商站商品详情只产生 `VIEW` 行为；其他类型可以通过行为 API 写入，并且已经用于预置演示数据和兴趣权重展示。

### 7.2 管理员审核

1. 用 `admin / admin123` 登录广告平台管理后台。
2. 进入「广告审核」，种子数据中待审核的广告包括「星野 Air 轻薄本开学季」「奶油肌气垫新品首发」等。
3. 打开一条待审核广告，填写审核意见（驳回时必填），点击「通过审核」或「驳回广告」。
4. 通过后广告状态变为「待投放」，还需要对应商家的广告投放商账号启动投放。

### 7.3 电商提交广告 → 管理员审核 → 投放商启动 → 媒体展示

1. 打开星选商城 → 商家中心，登录 `xingye / merchant123`。
2. 在「广告投放」页选择一件在售商品，填写广告名称、创意标题、副标题、总预算、计费模式与出价，点击「提交平台审核」。
   - 商城会调用平台接口创建广告，平台返回广告编号；
   - 商城本地写入一条提交记录，随后通过平台状态接口刷新为「待审核」。
3. 使用 `admin / admin123` 在广告平台通过审核。
4. 使用 `xingye / merchant123` 登录广告平台投放商工作台，进入该广告详情，点击「启动投放」。
   - 也可以追加预算、暂停投放、暂停后恢复，或被驳回后修改素材重新提交。
5. 使用之前浏览过同分类商品的 `uid` 打开任一媒体站。
   - 刚启动且从未被展示过的新广告会优先被召回（同一兴趣分类内优先展示未展示过的最新广告）；
   - 之后广告按最近展示时间轮换，避免老广告长期占据广告位。
6. 在媒体端触发曝光、点击。平台会生成 `billing_record`，并在广告主/媒体/管理员三端实时汇总。

种子数据中已预先启动了数码、美妆、食品、运动等分类的广告；此外还有一条已通过审核但未启动的广告「星野 Watch S 运动健康季」，可以在投放商工作台体验启动流程。

### 7.4 广告位提供者与结算

1. 用 `pub_news / pub123` 登录平台，进入「广告位提供者工作台」。
   - 「媒体概览」查看广告位、曝光、点击、媒体收入、待结算与最近结算单；
   - 「广告位管理」可新增/编辑广告位（种子内置 `news_top_banner`、`news_sidebar`；闪光微博内置 `feed_inline`；映界视频内置 `video_preroll`）；
   - 「数据报表」可按日期范围查看广告位/广告维度的曝光、点击、CTR、流水与分成；
   - 「结算账单」查看历史结算单和最近计费流水。
2. 用管理员账号进入「结算中心」，选择某个媒体会员点击「生成结算单」。
   - 结算单会锁定该媒体当前所有未结算计费记录；
   - 之后在管理员和广告位提供者两端均可查看。
3. 新广告位被创建后，媒体站点页面不会自动开始请求它；页面只请求配置文件中指定的 `slotCode`。如果要做新广告位，请同步修改对应媒体站 `application.properties` 的 `ad.slot.*` 并重启 Tomcat。管理员后台的广告位状态、轮换、统计和结算仍会正常工作。

### 7.5 用户兴趣档案维护

1. 管理员后台 →「兴趣档案」，可按访客标识搜索（如 `u_demo_lin`）。
2. 进入档案详情：
   - 查看兴趣分类、权重、行为次数、最近行为明细；
   - 手动添加/覆盖某分类权重；
   - 删除某分类；
   - 点击「根据历史行为重建」：使用 `user_behavior` 重新聚合权重，**会覆盖管理员手工修改的权重**。
3. 调整后，带该访客标识再次打开媒体站，广告召回结果会立即发生变化。例如把 `u_demo_lin` 的数码分类删除并只保留运动，则媒体只匹配运动分类广告。

---

## 8. 业务规则

### 8.1 会员、账号与归属

- `member`：平台会员，包括电商会员 `ECOMMERCE` 和媒体会员 `MEDIA`。
- `platform_user`：
  - `ADMIN`：管理员，可管理全平台；
  - `ADVERTISER`：必须绑定 `ECOMMERCE` 会员，并填写 `merchant_id` 和 `merchant_name`；广告、数据均按 `merchant_id` 隔离；
  - `SLOT_PROVIDER`：必须绑定 `MEDIA` 会员；广告位、报表、结算均按 `member_id` 隔离。
- 管理员通过「平台账号」为电商商家创建投放商账号，为媒体创建广告位提供者账号。
- 管理员无法停用自己当前正在登录的管理员账号（避免把唯一管理员锁在门外）。
- 会员停用后，其 API 请求会在 `ApiAuthFilter` 中立即被拒绝；`WebAuthFilter` 在登录时校验账号与会员状态。演示中禁用会员后，建议重新登录相关后台验证效果。

### 8.2 行为、兴趣与精准匹配

1. 电商站调用 `POST /api/v1/behavior`，平台校验会员类型为 `ECOMMERCE`。
2. 同一个 `eventId` 幂等：重复上报只返回 `duplicate=true`，不会重复累加权重。
3. 行为写入 `user_behavior`，并在同一事务里执行：

```sql
INSERT INTO user_interest (user_key, category, weight, event_count, updated_at)
VALUES (?, ?, ?, 1, NOW())
ON DUPLICATE KEY UPDATE
  weight = weight + VALUES(weight),
  event_count = event_count + 1,
  updated_at = VALUES(updated_at);
```

4. 媒体调用 `POST /api/v1/ad/serve` 时：
   - 验证媒体会员与广告位归属，广告位必须为 `ENABLED`；
   - 读取该 `uid` 的 `user_interest`；
   - 只选择与该用户任一兴趣分类一致、`status='ACTIVE'`、预算未耗尽、投放商账号正常、所属电商会员正常的广告；
   - 排序规则：**兴趣权重高的分类优先** → 同一分类内优先未展示过的广告（`last_served_at IS NULL`，最新创建的优先）→ 其余按 `last_served_at` 最早优先轮换；
   - 每次召回后将该广告的 `last_served_at` 设为当前时间（微秒精度），因此新广告启动后能立刻获得曝光，之后同分类广告轮流展示；
   - 把请求、召回广告列表、当时的兴趣快照写入 `ad_request`。
5. 返回的广告素材包含标题、副标题、图片地址、落地页、商品分类、广告主/商家名称。平台不会返回与用户兴趣分类无关的在投广告。

### 8.3 广告状态与审核

```text
电商提交/投放商新建
        │
        ▼
    PENDING ──管理员驳回──► REJECTED ──投放商修改重提──► PENDING
        │
        └──管理员通过──► APPROVED ──投放商启动──► ACTIVE ──投放商暂停──► PAUSED
                                                                          │
                                                             投放商恢复 ──┘
ACTIVE ──预算耗尽──► COMPLETED ──投放商追加预算──► APPROVED ──再次启动──► ACTIVE
```

- 新提交的广告均为 `PENDING`；电商站或平台投放商创建都必须经过管理员审核。
- 管理员通过后为 `APPROVED`，需要投放商手动「启动投放」。
- `REJECTED` 广告可由投放商修改素材、预算、出价后重新提交，平台记录一条 `RESUBMITTED` 审核历史。
- 广告预算消耗完时自动变为 `COMPLETED`；追加预算后恢复为 `APPROVED`，需要再次启动。
- 管理员审核记录写入 `campaign_audit`，在管理员与投放商详情页展示。

### 8.4 曝光、点击与幂等

- 平台曝光接口验证：
  - `requestId` 存在且属于当前媒体会员；
  - 该广告确实出现在这次 `ad_request.served_campaign_ids` 中；
  - 同一个 `event_id` 只记账一次，重复请求返回 `duplicate=true`，不会重复扣费。
- 媒体浏览器曝光回传由 `ads.js` 在广告进入视口 35% 时触发（也兼容不支持 `IntersectionObserver` 的浏览器）；点击链接时还会补报一次曝光。
- 媒体后台用 `imp-<requestId>-<campaignId>` / `clk-<requestId>-<campaignId>` 作为稳定事件 ID，因此同一广告请求、同一广告的曝光和点击天然幂等。媒体本地 `ad_event_log` 也按 `(event_type, event_id)` 唯一保存。
- 点击时平台只返回创建广告时保存的 `landing_url`；媒体 `/go` 校验其只能是 `http(s)://` 或以单斜杠 `/` 开头的站内相对路径，避免开放重定向。

### 8.5 计费与结算

- 计费模式：
  - **CPM**：每次曝光按 `bid_amount / 1000` 计费；点击不计费。
  - **CPC**：每次点击按 `bid_amount` 计费；曝光不计费。
- 每次曝光/点击都会写入一条 `billing_record`（非计费事件金额为 0）；`cost` 为广告主消耗，`media_income = cost × 媒体会员 revenue_share`，`platform_fee = cost - media_income`。
- 种子媒体分成比例为 80%（`revenue_share = 0.8000`），可在管理员会员管理中修改。
- 扣费在同一事务中锁定广告行并更新 `budget_spent`；若剩余预算不足一次完整扣费，按剩余预算封顶，随后广告变为 `COMPLETED`。
- 管理员生成结算单时：
  - 锁定该媒体全部 `settlement_id IS NULL` 的计费记录；
  - 统计曝光数、点击数、广告流水、媒体应得、平台服务费；
  - 记录结算区间、生成结算单号，并回写 `billing_record.settlement_id`；
  - 结算单生成后不能重复结算，媒体端只能查看。
- 广告位底价 `floor_price` 目前仅作为广告位展示信息，不参与自动计费；自动计费使用广告活动的 `bid_amount`。

---

## 9. 开放 API

所有平台开放 API 的根地址默认为 `http://localhost:8080/ad-platform`。

### 9.1 鉴权

只有 `/api/v1/health` 是公开的；其他接口均须带以下请求头：

| 请求头 | 值 |
| --- | --- |
| `X-Member-Code` | 会员编码，如 `EC_STARMALL`、`MEDIA_MORNING` |
| `X-Api-Key` | 该会员的 API Key |
| `X-Timestamp` | 当前 Unix 毫秒时间戳，允许 ±5 分钟误差 |
| `X-Nonce` | 每次请求唯一的随机串（建议 UUID） |
| `X-Signature` | HMAC-SHA256 结果的小写十六进制 |

签名原文（canonical string）为：

```text
POST + "\n" +
requestURI + "\n" +       # 必须包含上下文路径，如 /ad-platform/api/v1/ad/serve
timestamp + "\n" +
nonce + "\n" +
sha256Hex(原始请求体的 UTF-8 字节)
```

```text
signature = lowerHex(HMAC-SHA256(api_secret, canonical))
```

- 会员停用、API Key 错误、签名错误、时间戳过期、重复 Nonce 都会返回 `401`（会员停用为 `403`）。
- 时间戳与服务器时间相差超过 5 分钟会被拒绝，请保持各机器时钟同步。
- 下单、行为、广告回传等写接口都做了幂等/归属校验，不会因函数重试而重复记账。

**Python 签名示例：**

```python
import time, uuid, hashlib, hmac, json, urllib.request

BASE = "http://localhost:8080"
MEMBER = "MEDIA_MORNING"
API_KEY = "ak_news_b83e4c1a90d7"
API_SECRET = "sk_news_6d2b9f4a1c7e3b805f9d2a6c4e8b1f73"

def signed_post(url_path, payload, member=MEMBER, api_key=API_KEY, secret=API_SECRET):
    raw = json.dumps(payload, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
    ts = str(int(time.time() * 1000))
    nonce = str(uuid.uuid4())
    canonical = "POST\n" + url_path + "\n" + ts + "\n" + nonce + "\n" + hashlib.sha256(raw).hexdigest()
    signature = hmac.new(secret.encode(), canonical.encode(), hashlib.sha256).hexdigest()
    req = urllib.request.Request(
        BASE + url_path, data=raw, method="POST",
        headers={
            "Content-Type": "application/json;charset=UTF-8",
            "X-Member-Code": member,
            "X-Api-Key": api_key,
            "X-Timestamp": ts,
            "X-Nonce": nonce,
            "X-Signature": signature,
        },
    )
    with urllib.request.urlopen(req) as resp:
        return json.loads(resp.read().decode("utf-8"))

# url_path 必须包含 /ad-platform 上下文
result = signed_post("/ad-platform/api/v1/ad/serve", {
    "userKey": "u_demo_lin", "slotCode": "news_top_banner", "count": 1
})
print(result)
```

### 9.2 响应格式

成功：

```json
{"success": true, "code": "OK", "message": "ok", "data": {}}
```

失败：HTTP 状态码为 4xx/5xx，`success=false`，并带一个稳定的 `code` 与中文 `message`：

```json
{"success": false, "code": "BAD_SIGNATURE", "message": "签名校验失败", "data": null}
```

### 9.3 平台接口清单

| 方法 | 路径 | 调用方类型 | 作用 |
| --- | --- | --- | --- |
| GET/POST | `/api/v1/health` | 公开 | 健康检查，包含数据库连通性 |
| POST | `/api/v1/behavior` | 电商会员 | 实时上报商品浏览行为 |
| POST | `/api/v1/campaigns/submit` | 电商会员 | 提交新建广告（素材 + 预算） |
| POST | `/api/v1/campaigns/status` | 电商会员 | 批量查询商家广告的审核/投放状态 |
| POST | `/api/v1/ad/serve` | 媒体会员 | 带 `uid` 请求匹配广告 |
| POST | `/api/v1/ad/impression` | 媒体会员 | 回传曝光 |
| POST | `/api/v1/ad/click` | 媒体会员 | 回传点击并取回落地页 |

#### POST `/api/v1/behavior`

```json
{
  "eventId": "ec-4c9c6d31-...",
  "userKey": "u_demo_lin",
  "productId": "1",
  "productName": "星野 X1 旗舰手机",
  "category": "数码",
  "eventType": "VIEW",
  "occurredAt": 1766400000000
}
```

- `eventType`：`VIEW / SEARCH / FAVORITE / CART / PURCHASE`。
- 成功返回 `{"duplicate": false, "eventWeight": 1.0, "category": "数码", "userKey": "u_demo_lin"}`。

#### POST `/api/v1/campaigns/submit`

```json
{
  "merchantId": 1,
  "campaignName": "星野 X1 影像旗舰上市",
  "productId": "1",
  "productName": "星野 X1 旗舰手机",
  "category": "数码",
  "creative": {
    "title": "星野 X1 影像旗舰 · 夜景也清晰",
    "subtitle": "2 亿像素主摄 · 5500mAh 长续航",
    "imageUrl": "/ecommerce/assets/img/products/phone.svg",
    "landingUrl": "/ecommerce/product?id=1"
  },
  "budgetTotal": 5000,
  "billingModel": "CPM",
  "bidAmount": 60
}
```

- 平台根据 `member + merchantId` 找到对应的广告投放商账号，检查账号状态；如果找不到，会返回 `ADVERTISER_NOT_FOUND`，此时请让管理员在「平台账号」中创建对应投放商账号。
- 新建广告状态为 `PENDING`，不在媒体展示，直到管理员审核通过并启动。

#### POST `/api/v1/campaigns/status`

```json
{"merchantId": 1, "campaignIds": [1, 2, 6]}
```

返回 `campaigns` 数组，包含 `campaignId/status/auditRemark/budgetTotal/budgetSpent/updatedAt`。商城商家广告页用它刷新本地记录。

#### POST `/api/v1/ad/serve`

```json
{"userKey": "u_demo_lin", "slotCode": "news_top_banner", "count": 1, "context": "news-home"}
```

#### POST `/api/v1/ad/impression`

```json
{"requestId": "<serve 返回的 requestId>", "campaignId": 1, "eventId": "imp-...", "occurredAt": 1766400000000}
```

#### POST `/api/v1/ad/click`

同上，返回数据中包含 `landingUrl`。

> 媒体站浏览器端不直接调用平台接口。浏览器只调用媒体自己的 `/api/ad/impression` 和 `/go`；媒体服务端再使用自己的会员凭据调用平台。这样可以隐藏 API Secret，并把媒体本地日志与平台记录分开。
>
> 安全提示：请不要把会员 API Secret 写进任何前端代码。

### 9.4 媒体站内部浏览器接口

| 方法 | 路径 | 参数 | 说明 |
| --- | --- | --- | --- |
| POST | `/api/ad/impression` | 表单 `requestId`、`campaignId` | 浏览器曝光回传，媒体服务端转发平台，返回 204 |
| GET | `/go` | `requestId`、`campaignId` | 媒体服务端回传点击并 302 到平台返回的落地页 |

---

## 10. 数据库设计

### 10.1 广告平台 `adcloud_platform`

| 表 | 说明 |
| --- | --- |
| `member` | 会员（电商/媒体）、API 凭据、媒体分成比例、状态 |
| `platform_user` | 管理员 / 广告投放商 / 广告位提供者账号，记录会员与商家归属 |
| `ad_slot` | 广告位，按会员隔离，含类型、尺寸、底价、启停 |
| `ad_campaign` | 广告预算、计费模式/出价、状态、轮换时间 |
| `ad_creative` | 广告素材，一对一关联广告 |
| `campaign_audit` | 审核与重提历史 |
| `user_behavior` | 电商上报行为，按 `event_id` 幂等 |
| `user_interest` | 用户分类兴趣权重，唯一键 `(user_key, category)` |
| `ad_request` | 每次广告请求与召回广告列表、兴趣快照 |
| `ad_impression` | 曝光事件 |
| `ad_click` | 点击事件 |
| `billing_record` | 每次曝光/点击的计费流水 |
| `settlement` | 按媒体的结算单 |

### 10.2 电商 `adcloud_ecommerce`

`shopper`（商城用户与 `passport_key`）、`merchant`（商家，ID 与平台投放商 `merchant_id` 对应）、`category`、`product`、`behavior_log`（本地上报日志）、`ad_submission`（广告提交本地记录）。

### 10.3 媒体独立库

| 数据库 | 业务内容表 | 公共集成日志表 |
| --- | --- | --- |
| `adcloud_news` | `article` | `ad_request_log`、`ad_event_log` |
| `adcloud_feed` | `post`、`trending` | 同上 |
| `adcloud_video` | `video` | 同上 |

三个媒体数据库中的业务表内容彼此不同；日志表只记录该媒体自己的请求与回传结果。每个媒体库只由自己的 WAR 访问。

### 10.4 跨数据库的边界

- 广告平台不查询电商或媒体库；电商/媒体不查询平台库。
- 平台需要的商家归属、媒体归属由平台自己的 `platform_user`、`member`、`ad_slot` 保存。
- 商城提交广告时，平台创建广告并把 `campaignId` 返回给商城；商城把该 ID 存在自己的 `ad_submission` 中用于之后查询状态。
- 「同一个用户」通过 `user_key` 字符串在平台行为/兴趣表中关联；电商端从不读取媒体日志，媒体端也不读取电商日志。
- 种子数据中的 `merchant_id`、`member_id` 使用相同编号只是为了让演示账号对应，运行时所有校验都通过接口与平台本地数据完成。

---

## 11. 关键配置说明

| 配置项 | 站点 | 默认值 | 说明 |
| --- | --- | --- | --- |
| `db.url` | 全部 | `jdbc:mysql://127.0.0.1:3306/adcloud_xxx?...` | 各自独立数据库 |
| `db.username` / `db.password` | 全部 | `adcloud` / `adcloud123` | 数据库账号 |
| `platform.base-url` | 电商、三个媒体 | `http://localhost:8080/ad-platform` | 平台地址 |
| `member.code` | 电商、三个媒体 | 见种子会员 | 调用平台的会员编码 |
| `member.api-key` / `member.api-secret` | 电商、三个媒体 | 见种子会员 | 接口凭据 |
| `media.news.context` / `feed` / `video` | 电商 | `/news-site` / `/feed-site` / `/video-site` | 生成媒体预览链接 |
| `ad.slot.top` / `ad.slot.side` | 新闻站 | `news_top_banner` / `news_sidebar` | 首页与侧边栏所用的广告位编码 |
| `ad.slot.inline` | 闪光微博 | `feed_inline` | 信息流广告位编码 |
| `ad.slot.preroll` | 映界视频 | `video_preroll` | 视频前贴片广告位编码 |

- 数据库端口不一致时只需改对应站点 `db.url`。
- Tomcat 端口/主机不一致时，修改电商与媒体站的 `platform.base-url`。
- 默认数据库 URL 中的 `useSSL=false&allowPublicKeyRetrieval=true&serverTimezone=Asia/Shanghai` 已针对本地 MySQL 8/9 的默认认证方式配置。
- 如 Redis、CDN 等未使用；本项目不依赖外部服务。

### 时间与日期

- 平台、电商、媒体统一使用 `Asia/Shanghai` 连接时区，页面时间格式为 `yyyy-MM-dd HH:mm`。
- 业务数据中的「近 7 日」统计基于数据库当前日期；导入种子数据后会立即看到模拟的近 6 天广告请求、曝光、点击与消耗。

---

## 12. 安全设计

- 密码使用 PBKDF2-HMAC-SHA256（随机盐、120000 次迭代）存储，登录采用常量时间摘要比较。
- 平台后台按角色路径进行会话校验；电商商家中心独立登录校验；投放商/媒体提供者的数据查询按 `member_id`/`merchant_id` 归属过滤。
- 站点间 API 使用会员 API Key + HMAC-SHA256 签名，并校验时间窗与 Nonce 防重放。
- 行为 `eventId`、曝光/点击事件 ID、媒体本地事件日志均有唯一约束与幂等处理。
- SQL 全部使用 PreparedStatement；动态排序仅从固定白名单取值。
- JSP 页面中的业务字段使用 HTML 转义；页面标题同样使用转义后再输出。
- 后台操作都做对象归属与状态前置检查（如只有当前商家的广告才能启动/暂停/追加预算，只有驳回的广告可以重提）。
- 媒体点击跳转使用平台返回的落地页并校验 URL，不接受外部任意 URL。
- 公开页面无远程 CDN、无外链字体、无任何第三方跟踪脚本，离线环境也能完整运行。

> 作为课程设计项目，尚未实现：完整 CSRF Token、登录失败锁定、短信/邮箱验证、图片上传与病毒扫描、API 限流、单点登录/统一通行证、集群会话复制和真实支付结算接口。相关边界见第 14 节。

---

## 13. 常见问题与排查

**1）访问 `/ad-platform` 返回 404**

- 确认 `ad-platform.war` 已复制到 Tomcat `webapps`，上下文名必须为 `ad-platform`。
- 若修改过 WAR 文件名，需同步修改所有站点的 `platform.base-url`。
- 查看 `logs/catalina.*.log` 与 `logs/localhost.*.log`。

**2）页面 500 / JSP 编译错误**

- 确认使用 JDK 17+ 与 Tomcat 10.1+，而不是 Tomcat 9。
- 确认没有删除各站点 `WEB-INF/web.xml` 中 JSP Servlet 的 `compilerSourceVM=17` / `*.jspf` 配置。
- 若之前部署过旧版本，先停止 Tomcat，清理 `work/` 下对应站点目录再启动。

**3）商城商品页提示「广告平台暂未同步成功」**

- 检查广告平台是否已启动：`GET http://localhost:8080/ad-platform/api/v1/health`。
- 检查电商配置中的 `platform.base-url`、会员编码和 API Key/Secret。
- 广告平台不可用不会阻塞商城页面，只会让本次浏览上报失败并在足迹中显示「待重试」。

**4）媒体广告位为空 / 显示空状态**

- 页面顶部访客标识必须存在（可用预览链接或手工输入 `u_demo_lin`）。
- 平台 `user_interest` 中必须有该访客的兴趣记录；可以先用对应访客浏览商品。
- 广告必须是 `ACTIVE`、审核通过且已启动、预算未用完、所属投放商和电商会员正常。
- 媒体站 `ad.slot.*` 配置的广告位编码必须已存在且为 `ENABLED`，并归属于当前媒体会员。
- 如果之前手动删除/重建了兴趣分类（如只剩运动），请使用匹配运动分类的广告或重新浏览数码商品。

**5）媒体页面有广告但一直没有曝光/点击数据**

- 曝光由浏览器 JS 在广告进入视口时触发，需要浏览器启用 JavaScript；控制台/网络里可观察 `/api/ad/impression` 请求。
- 点击广告会经过 `/go`；如平台不可用，点击会回落到媒体首页，请检查平台服务与会员凭据。
- `ads.js` 中使用的广告数据属性由媒体服务端渲染；不要用纯文本复制页面遮挡真实广告节点。

**6）接口调用返回 401 BAD_SIGNATURE**

- canonical string 必须包含**上下文路径**（`/ad-platform/api/...`），而不是只有 `/api/...`。
- 签名串使用原始请求体（UTF-8）的 SHA-256，不要对 JSON 重新格式化后再签名而不使用同样的请求体。
- 请求头 `X-Timestamp` 以毫秒为单位，与服务器时钟相差不能超过 5 分钟。
- 检查 `member.code`、`api-key` 与 `api-secret` 是否与数据库 `member` 表一致。

**7）管理员进入了投放商页面 / 访问被重定向登录**

- 三类账号相互独立，请使用对应角色入口登录；侧边栏显示的入口由登录角色决定。
- 管理员账号默认只有 `admin / admin123`，创建新的管理员后请自行管理其状态。

**8）修改会员 API 凭据后所有媒体广告失效**

- 管理员后台创建/更新会员后，站点 `application.properties` 里的 `member.code / member.api-key / member.api-secret` 必须同步更新并重启对应站点。
- 会员停用后 API 立即失效；重新启用后恢复。

**9）MySQL 报 Access denied**

- 检查 MySQL 的 `adcloud` 用户是否按 `sql/00_init.sql` 创建，以及主机 `localhost` / `127.0.0.1` 是否授权。
- 修改站点 `db.username`、`db.password` 或重新执行授权语句。
- 如果 MySQL 端口不是 3306，请同步修改五个 `db.url`。

**10）种子日期看起来是相对时间**

- 种子数据使用 `DATE_SUB(NOW(), INTERVAL ...)` 生成，导入时间不同，图表显示的日期会自动落在导入日期附近；这是为了让首次启动时近 7 日趋势有数据。

---

## 14. 设计边界与已知限制

- **演示身份**：媒体站采用显式 `uid` 查询参数/Cookie 作为访客标识，便于课堂演示和观察。生产中应替换为平台签发的签名匿名通行证或受控 SSO，避免用户标识可被任意伪造。
- **媒体内容**：新闻、信息流、视频内容均为内置演示数据；视频站以海报卡片模拟短视频，不包含真实视频转码/播放/上传功能。
- **广告素材**：素材使用站内 SVG 示例图片，不对接对象存储；广告审核以文本/链接/图片地址为主，没有 OCR、图像审核或人工工单流程。
- **投放设置**：广告仅按商品分类兴趣匹配，未实现地域、时段、频次、人群包等高级定向；广告位底价目前只展示、不参与竞价。
- **计费结算**：计费为 CPM/CPC 演示模型；结算单生成后立即标记为已结算，未对接真实支付、发票、税务或对账中心。
- **安全边界**：未加入 CSRF Token、验证码、登录失败锁定、接口限流、图片上传扫描等生产级防护；演示密码与 API Secret 均公开在 README/种子 SQL 中，请在正式环境中更换。
- **部署边界**：站点会话为单机 Tomcat Session；多实例部署需要会话共享或负载均衡粘性会话。预览链接的媒体 context 通过电商配置项指定，重命名 WAR 后需要同步配置。
- **并发**：广告计费用数据库行锁与事件唯一键保证不会重复扣费；未做分布式锁和消息队列，高并发时建议把曝光/点击回传改为消息队列异步落库。
- **Cookie 同意与隐私**：项目用于技术课程演示，未实现 GDPR/个人信息保护相关的同意与撤回机制。

---

## 15. 运行与维护小贴士

- 重置数据库：在 MySQL 中删除五个 `adcloud_*` 库后重新执行 `sql/00_init.sql` ~ `sql/05_video.sql`（会丢失所有演示期间产生的数据）。
- 添加新媒体会员：管理员后台「会员管理」新建媒体会员 → 在「平台账号」新建绑定该会员的广告位提供者账号 → 在「广告位管理」新增广告位 → 同步配置到对应媒体站并重启。
- 添加新电商商家：需要在电商库增加商家和商品，并在广告平台后台为它创建投放商账号，填写与电商商家一致的 `merchant_id`；之后该商家才能在电商站提交广告并通过平台投放。
- 修改媒体分成：会员管理编辑媒体会员的 `revenue_share`，之后的新计费记录按新比例计算；历史计费记录不会追溯。
- 发版：改配置/代码后执行 `mvn clean package`，重新复制 WAR 并重启 Tomcat。  
- 本项目没有额外的后台服务、消息队列、Redis 或外部 CDN 依赖。

---

**ADPULSE 智投**：让对的人，在对的地方看见广告。
