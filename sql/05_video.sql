-- =====================================================================
-- 映界视频（短视频媒体网站）独立数据库：adcloud_video
-- 包含：短视频内容、本地广告请求日志、本地曝光/点击回传日志
-- =====================================================================
CREATE DATABASE IF NOT EXISTS adcloud_video
    DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE adcloud_video;

SET NAMES utf8mb4;

CREATE TABLE video (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    title VARCHAR(160) NOT NULL,
    creator VARCHAR(60) NOT NULL,
    handle VARCHAR(60) NOT NULL,
    description VARCHAR(500) DEFAULT '',
    category VARCHAR(30) NOT NULL,
    duration_seconds INT NOT NULL DEFAULT 0,
    likes INT NOT NULL DEFAULT 0,
    comments INT NOT NULL DEFAULT 0,
    shares INT NOT NULL DEFAULT 0,
    plays INT NOT NULL DEFAULT 0,
    poster_key VARCHAR(30) NOT NULL DEFAULT 'default',
    published_at DATETIME NOT NULL,
    INDEX idx_video_plays (plays),
    INDEX idx_video_category (category)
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
    INDEX idx_video_req_time (created_at),
    INDEX idx_video_req_slot (slot_code)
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
    UNIQUE KEY uk_video_event (event_type, event_id),
    INDEX idx_video_event_time (created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO video (id, title, creator, handle, description, category, duration_seconds, likes, comments, shares, plays, poster_key, published_at) VALUES
(1, '在城市霓虹里，等一场风', '林深见鹿', 'linshen_', '把镜头架在天桥边，记录下班晚高峰的车流与霓虹。风起的时候，整座城市像一片流动的星空。', '城市', 58, 128000, 3200, 9100, 1826000, 'neon', DATE_SUB(NOW(), INTERVAL 1 DAY)),
(2, '凌晨四点的早餐铺', '一只糯米团', 'nuomituan', '跟着开了二十年的早餐铺老板，看看一座城市最早醒来的样子。', '美食', 74, 89000, 2100, 6700, 961000, 'food', DATE_SUB(NOW(), INTERVAL 2 DAY)),
(3, '雪山日出延时摄影', '远山有信', 'far_mountain', '在海拔四千米等了两天，终于拍到日照金山。所有等待在那一刻都有了答案。', '旅行', 62, 76000, 1800, 5200, 872000, 'mountain', DATE_SUB(NOW(), INTERVAL 3 DAY)),
(4, '一支舞，献给下雨的傍晚', '小满跳舞', 'xiaoman_dance', '雨声是最好的伴奏。在空荡的舞蹈房里跳完这支舞，送给每一个认真生活的人。', '舞蹈', 47, 53000, 1300, 3800, 643000, 'dance', DATE_SUB(NOW(), INTERVAL 4 DAY)),
(5, '周末去海边吹风', '周末出逃计划', 'weekend_escape', '没有行程表的两天：看海、散步、在民宿的阳台上发呆。', '旅行', 51, 41000, 920, 2300, 532000, 'travel', DATE_SUB(NOW(), INTERVAL 5 DAY)),
(6, '猫主子第一次看见雪', '猫猫观察员', 'cat_observer', '它先是警惕地闻了闻，然后在雪地里踩出了第一串梅花印。', '萌宠', 39, 96000, 2800, 8200, 721000, 'pet', DATE_SUB(NOW(), INTERVAL 6 DAY)),
(7, '用一把吉他弹完整个夏天', '阿屿的琴房', 'ayu_guitar', '没有复杂的编曲，只有一把吉他、一个下午和窗外没停过的蝉鸣。', '音乐', 66, 39000, 850, 2100, 491000, 'music', DATE_SUB(NOW(), INTERVAL 7 DAY)),
(8, '折叠屏的一天', '数字生活家', 'digital_life', '从早高峰地铁到晚上追剧，记录折叠屏作为主力机的一天。', '数码', 45, 28000, 610, 1200, 381000, 'tech', DATE_SUB(NOW(), INTERVAL 8 DAY)),
(9, '十五分钟居家燃脂跟练', '小鹿教练', 'coach_lulu', '不需要器械，跟着节奏完成一组低冲击燃脂训练。运动前请先热身。', '运动', 902, 58000, 1400, 4600, 611000, 'fitness', DATE_SUB(NOW(), INTERVAL 9 DAY)),
(10, '电影感运镜教学：让镜头会呼吸', '切片电影社', 'film_club', '推、拉、摇、移之外，更重要的是节奏。用三个简单练习，让你的镜头开始讲故事。', '影视', 58, 45000, 1100, 3400, 452000, 'film', DATE_SUB(NOW(), INTERVAL 10 DAY));
