-- =====================================================================
-- 晨星新闻（新闻媒体网站）独立数据库：adcloud_news
-- 包含：新闻文章、本地广告请求日志、本地曝光/点击回传日志
-- =====================================================================
CREATE DATABASE IF NOT EXISTS adcloud_news
    DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE adcloud_news;

SET NAMES utf8mb4;

CREATE TABLE article (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    title VARCHAR(200) NOT NULL,
    summary VARCHAR(500) NOT NULL,
    content TEXT NOT NULL,
    category VARCHAR(30) NOT NULL,
    author VARCHAR(60) NOT NULL,
    cover_key VARCHAR(30) NOT NULL DEFAULT 'default',
    is_featured TINYINT NOT NULL DEFAULT 0,
    views INT NOT NULL DEFAULT 0,
    published_at DATETIME NOT NULL,
    INDEX idx_article_category (category),
    INDEX idx_article_published (published_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE ad_request_log (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    platform_request_id VARCHAR(64) NULL COMMENT '广告平台返回的请求 ID',
    user_key VARCHAR(64) NOT NULL,
    slot_code VARCHAR(64) NOT NULL,
    page_label VARCHAR(100) DEFAULT '',
    result_status VARCHAR(16) NOT NULL COMMENT 'MATCHED / EMPTY / FAILED',
    campaign_ids VARCHAR(255) DEFAULT '',
    error_message VARCHAR(255) DEFAULT '',
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_news_req_time (created_at),
    INDEX idx_news_req_slot (slot_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE ad_event_log (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    event_type VARCHAR(16) NOT NULL COMMENT 'IMPRESSION / CLICK',
    platform_request_id VARCHAR(64) NOT NULL,
    campaign_id BIGINT NOT NULL,
    event_id VARCHAR(80) NOT NULL,
    result_status VARCHAR(16) NOT NULL,
    response_message VARCHAR(255) DEFAULT '',
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uk_news_event (event_type, event_id),
    INDEX idx_news_event_time (created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO article (id, title, summary, content, category, author, cover_key, is_featured, views, published_at) VALUES
(1, 'AI 助手走进社区：一场关于效率与温度的实验', '当生成式 AI 从写字楼走进社区服务中心，它改变的不只是办事速度，还有人与公共服务之间的关系。我们在一座城市的三个社区做了两周观察。',
'早上八点半，社区服务中心刚开门，72 岁的王阿姨已经站在自助终端前。她不会打字，只用语音说了一句“帮我查一下高龄补贴”，屏幕上的 AI 助手就把办理进度、所需材料和下一步提醒念了出来。\n\n这是“AI 社区助手”试点的第二周。过去，社区工作人员每天要花大量时间回答重复问题；现在，常见事项交给系统，遇到复杂情况再转人工。社区主任李敏说，变化最大的不是机器替人干了多少活，而是居民开始愿意主动来问。\n\n不过，技术并非万能。试点中，老年人更习惯方言，系统需要反复确认；涉及政策解释时，居民仍希望听到人的判断。项目团队因此保留了“一键转人工”，并让 AI 只做信息整理，不做最终决定。\n\n在效率与温度之间，社区选择了一条更慢但更稳的路：让技术处理重复，让人处理复杂。当地计划在年底前把试点扩展到更多街道，同时建立居民反馈机制，让每一次“听不懂”都成为下一次改进的依据。',
'科技', '沈知微', 'ai', 1, 12840, DATE_SUB(NOW(), INTERVAL 2 HOUR)),
(2, '从一杯冷萃开始的早晨：城市咖啡地图', '咖啡馆不再只卖咖啡。它们正在成为城市的客厅、移动办公室和陌生人相遇的入口。',
'清晨七点，街角的咖啡馆亮起第一盏灯。冷萃咖啡液从冰箱里取出，倒入装满冰块的玻璃杯，一杯带着柑橘和可可香气的早晨就这样开始。\n\n过去一年，这座城市新增了超过百家独立咖啡馆。它们中的许多没有开在商圈，而是藏进社区、书店和老厂房。店主们说，人们买的不仅是咖啡因，更是一段可以暂存的自己的时间。\n\n冷萃的流行并不偶然。它温和、稳定、适合外带，也符合年轻人“低糖、低负担”的消费偏好。而一份关于城市咖啡消费的调查显示，超过六成受访者会为了“空间氛围”再次光顾同一家店。\n\n从一颗咖啡豆到一杯冷萃，背后是种植、烘焙、冷链与城市生活的共同演化。下次路过一家新开的咖啡馆，不妨给自己十分钟，坐下看看街上的人。',
'生活', '顾南', 'coffee', 0, 3860, DATE_SUB(NOW(), INTERVAL 5 HOUR)),
(3, '新一代折叠屏发布：轻薄与续航如何兼得', '折叠屏手机正在走出“尝鲜”阶段。更轻的铰链、更大的电池和更成熟的软件适配，让它们第一次真正接近主力机。',
'折叠屏手机的关键矛盾一直很明确：展开时想要一块大屏，合上时又想做一台轻薄手机。电池容量、机身厚度与结构强度，往往只能三选二。\n\n本周发布的新一代产品给出了新的答案。厂商通过重新设计水滴铰链和采用更高能量密度的电池，把展开厚度压进了 4 毫米以内，同时保留了 5000mAh 级别电池。屏幕折痕依然是行业难题，但在日常使用中已经不明显。\n\n软件生态同样关键。更大的内屏意味着应用不能再简单放大，而要重新组织信息层级。多家厂商开始与主流应用合作，推出分栏、拖拽和悬停模式，让折叠屏从“能展开”走向“值得展开”。\n\n价格仍是普及的门槛。不过，当技术逐渐成熟、供应链成本下降，折叠屏很可能不再是少数人的玩具，而是高端手机市场的标准选项之一。',
'数码', '程野', 'fold', 0, 7650, DATE_SUB(NOW(), INTERVAL 8 HOUR)),
(4, '周末逃离城市：三条轻量骑行路线', '不需要专业装备，也不用请假远行。三条从市区出发、两小时内可达的骑行路线，适合把周末还给自己。',
'第一条路线沿着旧河道展开，全长约二十八公里，坡度平缓，沿途有连续的林荫和补给点，适合第一次尝试长距离骑行的人。\n\n第二条路线穿过城郊的稻田和村落，路面以乡道为主。清晨出发，可以在中午前抵达水库，附近的小饭馆有新鲜的鱼和时令蔬菜。\n\n第三条路线更有挑战，要翻过一座海拔不高但连续上坡的山。山顶可以看到整座城市的天际线，适合体力较好的骑友在傍晚出发，赶上日落。\n\n骑行前请检查刹车、胎压和灯光，佩戴头盔，并准备足够的水。路线再美，安全回家才是周末最好的结尾。',
'运动', '许野', 'ride', 0, 4210, DATE_SUB(NOW(), INTERVAL 1 DAY)),
(5, '秋冬护肤的关键，不是叠加而是修护', '当温度下降、空气变干，皮肤屏障更容易受损。敏感肌在秋冬最需要的，是减少刺激，而不是不断增加护肤步骤。',
'进入秋冬，很多人会发现皮肤变得紧绷、泛红，甚至开始起皮。此时盲目叠加功效型产品，往往会让屏障受损更加明显。\n\n皮肤科医生建议，护肤的第一步是“做减法”：减少高浓度酸类和频繁去角质，选择成分简洁、含神经酰胺或山茶花精粹等修护成分的产品。清洁也要温和，水温不宜过高。\n\n第二步是“保湿锁水”。补水之后，需要用面霜或乳液帮助锁住水分。质地不必越厚越好，关键是皮肤是否能够舒适耐受。\n\n第三步是坚持防晒。紫外线并不会因为天气变冷而消失，它仍然是皮肤光老化和屏障问题的重要诱因。与其追逐复杂的护肤流程，不如把基础修护做对，再根据皮肤状态逐步调整。',
'时尚', '林栀', 'skin', 0, 6020, DATE_SUB(NOW(), INTERVAL 28 HOUR)),
(6, '在快时代里慢下来：一份年度书单', '我们挑选了八本适合在周末慢慢读的书。它们不提供速成答案，却能帮你在喧闹中找回自己的节奏。',
'第一本书关于时间。作者没有教人如何“管理”每一分钟，而是提醒我们，真正重要的不是把日程排满，而是为值得的事情留白。\n\n第二本书是城市观察。它记录了一条街道二十年间的变化，从早餐铺到独立书店，从邻里寒暄到外卖骑手，细小叙事里藏着城市生活的真实温度。\n\n第三本书写给内向的人。它不鼓励你变得外向，而是帮助你理解自己的能量来源，在需要表达的时候找到合适的方法。\n\n此外，书单里还有一杯咖啡的历史、一组关于睡眠的科普、一本家庭摄影集和两部小说。阅读的意义不在于读了多少本，而在于有没有哪一句话，让你愿意停下来多想一会儿。',
'文化', '苏禾', 'book', 0, 2870, DATE_SUB(NOW(), INTERVAL 2 DAY)),
(7, '新能源汽车冬季续航实测：谁更抗冻', '低温是电动车续航的“期末考”。我们在零下几度的清晨，对五款热门车型进行了同一路线实测。',
'测试当天气温在零下 3 度到 2 度之间。所有车辆在前一晚完成充电，空调统一设定为 22 度，沿相同路线行驶，直到电量降至 10%。\n\n结果显示，五款车的实际续航普遍为标称续航的六成到七成。差距主要来自电池热管理策略、整车风阻和热泵空调的效率。配有热泵系统的车型在低速城市路况中表现更好，而高速路段仍然是能耗大户。\n\n值得注意的是，提前预热电池与座舱可以有效减少出发后短时间内的能耗。车主在冬季长途出行前，最好规划好补能节点，并预留更多安全余量。\n\n冬季续航没有单一答案。对于每天通勤在一百公里以内的用户，主流车型已经足够；经常跑长途的用户，则需要更关注补能网络和车辆的热管理能力。',
'汽车', '周行', 'ev', 0, 9340, DATE_SUB(NOW(), INTERVAL 53 HOUR)),
(8, '城市夜跑指南：把路灯当作节拍器', '夜幕之后，城市变成另一条跑道。夜跑让人放松，但安全永远应该排在配速前面。',
'晚上九点，公园的跑道比白天更热闹。下班后的人们换上跑鞋，戴着反光臂带，沿着熟悉的路灯开始自己的配速。\n\n夜跑的第一原则是可见。尽量穿浅色或带反光条的衣服，避免戴降噪耳机，确保能听见周围车辆和行人的声音。选择照明良好、人流稳定的路线，比追求新鲜的小巷更重要。\n\n第二原则是循序渐进。夜间身体温度下降、反应变慢，热身要充分。配速可以比白天稍慢，把注意力放在呼吸和步频上，而不是不断刷新纪录。\n\n最后，告诉家人或朋友你的路线和预计返回时间。跑步是为了更健康地回到生活里，而不是把安全交给运气。',
'运动', '陆遥', 'run', 0, 3380, DATE_SUB(NOW(), INTERVAL 3 DAY));
