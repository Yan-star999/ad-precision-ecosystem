-- =====================================================================
-- 闪光微博（图文信息流媒体）独立数据库：adcloud_feed
-- 包含：图文动态、热搜话题、本地广告请求日志、本地曝光/点击回传日志
-- =====================================================================
CREATE DATABASE IF NOT EXISTS adcloud_feed
    DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE adcloud_feed;

SET NAMES utf8mb4;

CREATE TABLE post (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    author VARCHAR(60) NOT NULL,
    handle VARCHAR(60) NOT NULL,
    content VARCHAR(1000) NOT NULL,
    topic VARCHAR(80) NOT NULL,
    image_key VARCHAR(30) NULL,
    likes INT NOT NULL DEFAULT 0,
    comments INT NOT NULL DEFAULT 0,
    reposts INT NOT NULL DEFAULT 0,
    posted_at DATETIME NOT NULL,
    INDEX idx_post_time (posted_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE trending (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    topic VARCHAR(80) NOT NULL,
    heat INT NOT NULL DEFAULT 0,
    tag VARCHAR(10) DEFAULT '',
    summary VARCHAR(160) DEFAULT '',
    INDEX idx_trending_heat (heat)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE ad_request_log (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    platform_request_id VARCHAR(64) NULL,
    user_key VARCHAR(64) NOT NULL,
    slot_code VARCHAR(64) NOT NULL,
    page_label VARCHAR(100) DEFAULT '',
    result_status VARCHAR(16) NOT NULL,
    campaign_ids VARCHAR(255) DEFAULT '',
    error_message VARCHAR(255) DEFAULT '',
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_feed_req_time (created_at),
    INDEX idx_feed_req_slot (slot_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE ad_event_log (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    event_type VARCHAR(16) NOT NULL,
    platform_request_id VARCHAR(64) NOT NULL,
    campaign_id BIGINT NOT NULL,
    event_id VARCHAR(80) NOT NULL,
    result_status VARCHAR(16) NOT NULL,
    response_message VARCHAR(255) DEFAULT '',
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uk_feed_event (event_type, event_id),
    INDEX idx_feed_event_time (created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO post (id, author, handle, content, topic, image_key, likes, comments, reposts, posted_at) VALUES
(1, '晚霞收藏家', 'sunset_hunter', '今天下班路上抬头看到的大片晚霞，像有人把橘子汽水打翻在了天空里。停下来拍了两分钟，城市忽然变得很温柔。', '城市晚霞', 'sunset', 3821, 246, 512, DATE_SUB(NOW(), INTERVAL 1 HOUR)),
(2, '城市漫游指南', 'citywalk_notes', '周末试着关掉导航，沿着一条没走过的街走了三公里。发现一家旧书店、两棵很大的梧桐，还有一家只卖三种面包的小店。', '周末去哪儿', 'city', 1204, 88, 162, DATE_SUB(NOW(), INTERVAL 3 HOUR)),
(3, '数码研究所', 'digital_lab', '新到的折叠屏上手用了两天：展开看文档很舒服，合上放进小包也不占地方。最惊喜的是续航，正常用一天完全够。', '新机上手', 'tech', 2140, 175, 340, DATE_SUB(NOW(), INTERVAL 5 HOUR)),
(4, '咖啡因研究所', 'caffeine_lab', '冷萃其实比想象中简单：粗研磨咖啡粉加冷水，冰箱里放十二个小时，过滤后加冰。清爽、不酸涩，早上出门带一杯刚好。', '冷萃咖啡', 'coffee', 867, 55, 92, DATE_SUB(NOW(), INTERVAL 8 HOUR)),
(5, '山茶实验室', 'camellia_lab', '换季护肤先别猛叠加。把清洁和去角质都放缓一点，选一支成分简单的修护精华，再做好保湿和防晒，皮肤会慢慢稳定下来。', '换季护肤', 'skin', 1450, 101, 220, DATE_SUB(NOW(), INTERVAL 10 HOUR)),
(6, '逐风跑团', 'run_with_wind', '今晚八点，老地方集合，五公里轻松跑。记得穿反光装备，戴耳机的话只戴一只。安全回家，才是每一次夜跑的终点。', '夜跑计划', 'run', 614, 32, 71, DATE_SUB(NOW(), INTERVAL 26 HOUR)),
(7, '书页之间', 'between_pages', '读到一句很喜欢的话：“慢下来不是浪费时间，而是把时间重新还给自己。” 今晚准备关掉手机，读完剩下半章。', '今日书单', NULL, 990, 47, 133, DATE_SUB(NOW(), INTERVAL 30 HOUR)),
(8, '闪光设计局', 'flash_design', '今天分享一个小练习：把页面上的装饰拿掉一半，只留下标题、正文和一张图。你会发现，留白本身也在讲故事。', '版式灵感', 'design', 732, 29, 86, DATE_SUB(NOW(), INTERVAL 34 HOUR)),
(9, '一只阿橘', 'orange_cat', '它把新买的纸箱霸占了整整一下午。现在最大的问题是：到底谁才是这个家的主人？', '猫咪日常', 'cat', 5100, 430, 612, DATE_SUB(NOW(), INTERVAL 2 DAY)),
(10, '晨星新闻', 'morningnews', '当 AI 助手走进社区，它改变的不只是办事速度。让技术处理重复，让人处理复杂，可能是这场实验里最值得记录的细节。', 'AI 与社区', NULL, 1210, 69, 177, DATE_SUB(NOW(), INTERVAL 52 HOUR));

INSERT INTO trending (id, topic, heat, tag, summary) VALUES
(1, '城市晚霞', 1289000, '沸', '刷屏朋友圈'),
(2, 'AI 与社区', 987000, '热', '效率之外的温度'),
(3, '换季护肤', 764000, '荐', '修护比叠加更重要'),
(4, '冷萃咖啡', 612000, '新', '三种豆子的冷萃实验'),
(5, '折叠屏新机', 548000, '热', '轻薄与续航的新平衡'),
(6, '周末 Citywalk', 433000, '新', '关掉导航的三公里'),
(7, '夜跑安全', 388000, '荐', '让路灯成为节拍器');
