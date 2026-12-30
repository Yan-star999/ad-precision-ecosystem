-- =====================================================================
-- ADPULSE 广告平台数据库（独立库：adcloud_platform）
-- 包含：会员、平台账号、广告位、广告/创意、审核、行为与兴趣、请求/曝光/点击、计费与结算
-- =====================================================================
CREATE DATABASE IF NOT EXISTS adcloud_platform
    DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE adcloud_platform;

SET NAMES utf8mb4;

-- ---------------------------------------------------------------------
-- 会员：电商与媒体都是广告平台的会员
-- ---------------------------------------------------------------------
CREATE TABLE member (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    member_code VARCHAR(40) NOT NULL UNIQUE COMMENT '会员编码，用于接口鉴权',
    name VARCHAR(100) NOT NULL,
    type VARCHAR(16) NOT NULL COMMENT 'ECOMMERCE / MEDIA',
    domain VARCHAR(255) DEFAULT '',
    contact_name VARCHAR(80) DEFAULT '',
    contact_email VARCHAR(120) DEFAULT '',
    api_key VARCHAR(64) NOT NULL UNIQUE,
    api_secret VARCHAR(128) NOT NULL,
    revenue_share DECIMAL(6,4) NOT NULL DEFAULT 0.8000 COMMENT '媒体分成比例 0~1',
    status VARCHAR(16) NOT NULL DEFAULT 'ACTIVE' COMMENT 'ACTIVE / DISABLED',
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_member_type (type),
    INDEX idx_member_status (status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------
-- 平台账号：系统管理员 / 广告投放商 / 广告位提供者
-- 广告投放商关联电商会员与商家；广告位提供者关联媒体会员
-- ---------------------------------------------------------------------
CREATE TABLE platform_user (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    username VARCHAR(50) NOT NULL,
    password_hash VARCHAR(200) NOT NULL,
    display_name VARCHAR(80) NOT NULL,
    role VARCHAR(20) NOT NULL COMMENT 'ADMIN / ADVERTISER / SLOT_PROVIDER',
    member_id BIGINT NULL,
    merchant_id BIGINT NULL COMMENT '投放商所属商家 ID（来自电商站商家体系）',
    merchant_name VARCHAR(100) NULL,
    email VARCHAR(120) DEFAULT '',
    status VARCHAR(16) NOT NULL DEFAULT 'ACTIVE',
    last_login_at DATETIME NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uk_username_role (username, role),
    INDEX idx_user_member (member_id),
    INDEX idx_user_merchant (member_id, merchant_id),
    CONSTRAINT fk_user_member FOREIGN KEY (member_id) REFERENCES member(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------
-- 媒体广告位
-- ---------------------------------------------------------------------
CREATE TABLE ad_slot (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    member_id BIGINT NOT NULL COMMENT '所属媒体会员',
    slot_code VARCHAR(64) NOT NULL,
    name VARCHAR(100) NOT NULL,
    format VARCHAR(16) NOT NULL COMMENT 'BANNER / FEED / VIDEO',
    width INT NOT NULL DEFAULT 0,
    height INT NOT NULL DEFAULT 0,
    floor_price DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    description VARCHAR(255) DEFAULT '',
    status VARCHAR(16) NOT NULL DEFAULT 'ENABLED' COMMENT 'ENABLED / DISABLED',
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE KEY uk_member_slot (member_id, slot_code),
    INDEX idx_slot_status (status),
    CONSTRAINT fk_slot_member FOREIGN KEY (member_id) REFERENCES member(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------
-- 广告活动（预算、计费模式、状态流转）
-- 状态：PENDING 待审核 / APPROVED 待投放 / ACTIVE 投放中 / PAUSED 已暂停
--       REJECTED 已驳回 / COMPLETED 已完成
-- ---------------------------------------------------------------------
CREATE TABLE ad_campaign (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    member_id BIGINT NOT NULL COMMENT '提交广告的电商会员',
    merchant_id BIGINT NOT NULL COMMENT '商家 ID',
    advertiser_id BIGINT NOT NULL COMMENT '投放商账号 ID',
    source VARCHAR(16) NOT NULL DEFAULT 'ECOMMERCE' COMMENT 'ECOMMERCE / PLATFORM',
    name VARCHAR(120) NOT NULL,
    product_id VARCHAR(64) NOT NULL,
    product_name VARCHAR(200) NOT NULL,
    category VARCHAR(50) NOT NULL COMMENT '用于与用户兴趣分类匹配',
    budget_total DECIMAL(12,4) NOT NULL DEFAULT 0,
    budget_spent DECIMAL(12,4) NOT NULL DEFAULT 0,
    billing_model VARCHAR(8) NOT NULL COMMENT 'CPM / CPC',
    bid_amount DECIMAL(10,4) NOT NULL,
    status VARCHAR(16) NOT NULL DEFAULT 'PENDING',
    audit_remark VARCHAR(255) NULL,
    submitted_at DATETIME NOT NULL,
    reviewed_by BIGINT NULL,
    reviewed_at DATETIME NULL,
    launched_at DATETIME NULL,
    paused_at DATETIME NULL,
    completed_at DATETIME NULL,
    last_served_at DATETIME(6) NULL COMMENT '最近一次被召回到媒体广告位的时间，用于在投广告轮换',
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_campaign_status (status),
    INDEX idx_campaign_category (category),
    INDEX idx_campaign_merchant (member_id, merchant_id),
    INDEX idx_campaign_advertiser (advertiser_id),
    CONSTRAINT fk_campaign_member FOREIGN KEY (member_id) REFERENCES member(id),
    CONSTRAINT fk_campaign_advertiser FOREIGN KEY (advertiser_id) REFERENCES platform_user(id),
    CONSTRAINT fk_campaign_reviewer FOREIGN KEY (reviewed_by) REFERENCES platform_user(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 广告创意素材（与广告一对一）
CREATE TABLE ad_creative (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    campaign_id BIGINT NOT NULL UNIQUE,
    title VARCHAR(120) NOT NULL,
    subtitle VARCHAR(255) DEFAULT '',
    image_url VARCHAR(500) DEFAULT '',
    landing_url VARCHAR(500) NOT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT fk_creative_campaign FOREIGN KEY (campaign_id) REFERENCES ad_campaign(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 审核与重提历史
CREATE TABLE campaign_audit (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    campaign_id BIGINT NOT NULL,
    admin_id BIGINT NULL COMMENT '重提记录为 NULL',
    action VARCHAR(20) NOT NULL COMMENT 'APPROVED / REJECTED / RESUBMITTED',
    remark VARCHAR(255) DEFAULT '',
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_audit_campaign (campaign_id),
    CONSTRAINT fk_audit_campaign FOREIGN KEY (campaign_id) REFERENCES ad_campaign(id) ON DELETE CASCADE,
    CONSTRAINT fk_audit_admin FOREIGN KEY (admin_id) REFERENCES platform_user(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------
-- 用户行为（由电商站实时上报）
-- ---------------------------------------------------------------------
CREATE TABLE user_behavior (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    event_id VARCHAR(80) NOT NULL UNIQUE COMMENT '上报幂等键',
    user_key VARCHAR(64) NOT NULL COMMENT '跨站访客标识',
    member_id BIGINT NOT NULL COMMENT '上报会员（电商）',
    product_id VARCHAR(64) NOT NULL,
    product_name VARCHAR(200) NOT NULL,
    category VARCHAR(80) NOT NULL,
    event_type VARCHAR(20) NOT NULL COMMENT 'VIEW / SEARCH / FAVORITE / CART / PURCHASE',
    weight DECIMAL(8,2) NOT NULL,
    occurred_at DATETIME(3) NOT NULL,
    received_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    INDEX idx_behavior_user (user_key, occurred_at),
    INDEX idx_behavior_category (category),
    CONSTRAINT fk_behavior_member FOREIGN KEY (member_id) REFERENCES member(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------
-- 用户兴趣档案（由行为累加，管理员可维护）
-- ---------------------------------------------------------------------
CREATE TABLE user_interest (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    user_key VARCHAR(64) NOT NULL,
    category VARCHAR(80) NOT NULL,
    weight DECIMAL(12,2) NOT NULL DEFAULT 0,
    event_count INT NOT NULL DEFAULT 0,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uk_interest_user_category (user_key, category),
    INDEX idx_interest_weight (user_key, weight)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------
-- 广告请求：每次媒体带 uid 请求广告记录一次，并保存当时召回的广告 ID
-- ---------------------------------------------------------------------
CREATE TABLE ad_request (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    request_id VARCHAR(64) NOT NULL UNIQUE,
    member_id BIGINT NOT NULL COMMENT '请求广告的媒体会员',
    slot_id BIGINT NOT NULL,
    user_key VARCHAR(64) NOT NULL,
    served_campaign_ids VARCHAR(255) NOT NULL DEFAULT '[]' COMMENT 'JSON 数组',
    profile_snapshot VARCHAR(500) DEFAULT '',
    context VARCHAR(200) DEFAULT '',
    ip VARCHAR(64) DEFAULT '',
    user_agent VARCHAR(255) DEFAULT '',
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_request_member (member_id),
    INDEX idx_request_user (user_key, created_at),
    INDEX idx_request_slot (slot_id),
    CONSTRAINT fk_request_member FOREIGN KEY (member_id) REFERENCES member(id),
    CONSTRAINT fk_request_slot FOREIGN KEY (slot_id) REFERENCES ad_slot(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 曝光事件（幂等 event_id）
CREATE TABLE ad_impression (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    event_id VARCHAR(80) NOT NULL UNIQUE,
    request_id VARCHAR(64) NOT NULL,
    campaign_id BIGINT NOT NULL,
    slot_id BIGINT NOT NULL,
    member_id BIGINT NOT NULL,
    user_key VARCHAR(64) NOT NULL,
    event_time DATETIME(3) NOT NULL,
    created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    INDEX idx_impression_campaign (campaign_id),
    INDEX idx_impression_member_time (member_id, event_time),
    INDEX idx_impression_time (event_time),
    CONSTRAINT fk_impression_request FOREIGN KEY (request_id) REFERENCES ad_request(request_id),
    CONSTRAINT fk_impression_campaign FOREIGN KEY (campaign_id) REFERENCES ad_campaign(id),
    CONSTRAINT fk_impression_slot FOREIGN KEY (slot_id) REFERENCES ad_slot(id),
    CONSTRAINT fk_impression_member FOREIGN KEY (member_id) REFERENCES member(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 点击事件（幂等 event_id）
CREATE TABLE ad_click (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    event_id VARCHAR(80) NOT NULL UNIQUE,
    request_id VARCHAR(64) NOT NULL,
    campaign_id BIGINT NOT NULL,
    slot_id BIGINT NOT NULL,
    member_id BIGINT NOT NULL,
    user_key VARCHAR(64) NOT NULL,
    event_time DATETIME(3) NOT NULL,
    created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    INDEX idx_click_campaign (campaign_id),
    INDEX idx_click_member_time (member_id, event_time),
    INDEX idx_click_time (event_time),
    CONSTRAINT fk_click_request FOREIGN KEY (request_id) REFERENCES ad_request(request_id),
    CONSTRAINT fk_click_campaign FOREIGN KEY (campaign_id) REFERENCES ad_campaign(id),
    CONSTRAINT fk_click_slot FOREIGN KEY (slot_id) REFERENCES ad_slot(id),
    CONSTRAINT fk_click_member FOREIGN KEY (member_id) REFERENCES member(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 结算单（按媒体、按批次锁定计费记录）
CREATE TABLE settlement (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    settlement_no VARCHAR(50) NOT NULL UNIQUE,
    member_id BIGINT NOT NULL,
    impression_count BIGINT NOT NULL DEFAULT 0,
    click_count BIGINT NOT NULL DEFAULT 0,
    gross_amount DECIMAL(14,4) NOT NULL DEFAULT 0,
    media_income DECIMAL(14,4) NOT NULL DEFAULT 0,
    platform_fee DECIMAL(14,4) NOT NULL DEFAULT 0,
    period_start DATETIME NULL,
    period_end DATETIME NULL,
    status VARCHAR(16) NOT NULL DEFAULT 'SETTLED',
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    paid_at DATETIME NULL,
    INDEX idx_settlement_member (member_id),
    CONSTRAINT fk_settlement_member FOREIGN KEY (member_id) REFERENCES member(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------------
-- 计费流水：每次曝光/点击一条，按 CPM/CPC 计算；结算时绑定 settlement_id
-- ---------------------------------------------------------------------
CREATE TABLE billing_record (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    event_type VARCHAR(16) NOT NULL COMMENT 'IMPRESSION / CLICK',
    event_id VARCHAR(80) NOT NULL,
    campaign_id BIGINT NOT NULL,
    member_id BIGINT NOT NULL COMMENT '获得广告收入的媒体会员',
    slot_id BIGINT NOT NULL,
    cost DECIMAL(12,4) NOT NULL DEFAULT 0 COMMENT '广告主消耗（免费事件为 0）',
    media_income DECIMAL(12,4) NOT NULL DEFAULT 0 COMMENT '媒体分成',
    platform_fee DECIMAL(12,4) NOT NULL DEFAULT 0 COMMENT '平台服务费',
    settlement_id BIGINT NULL,
    event_time DATETIME(3) NOT NULL,
    created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    UNIQUE KEY uk_billing_event (event_type, event_id),
    INDEX idx_billing_campaign (campaign_id),
    INDEX idx_billing_member (member_id, settlement_id),
    INDEX idx_billing_settlement (settlement_id),
    INDEX idx_billing_time (created_at),
    CONSTRAINT fk_billing_campaign FOREIGN KEY (campaign_id) REFERENCES ad_campaign(id),
    CONSTRAINT fk_billing_member FOREIGN KEY (member_id) REFERENCES member(id),
    CONSTRAINT fk_billing_slot FOREIGN KEY (slot_id) REFERENCES ad_slot(id),
    CONSTRAINT fk_billing_settlement FOREIGN KEY (settlement_id) REFERENCES settlement(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- =====================================================================
-- 初始化数据
-- =====================================================================

INSERT INTO member (id, member_code, name, type, domain, contact_name, contact_email, api_key, api_secret, revenue_share, status, created_at, updated_at) VALUES
(1, 'EC_STARMALL', '星选商城', 'ECOMMERCE', 'http://localhost:8080/ecommerce', '顾星选', 'ops@starmall.demo', 'ak_ec_7c41a9f0d25b', 'sk_ec_3f8a1d6c9b2e7a405d1c6e8b3a9f2d74', 1.0000, 'ACTIVE', DATE_SUB(NOW(), INTERVAL 45 DAY), DATE_SUB(NOW(), INTERVAL 45 DAY)),
(2, 'MEDIA_MORNING', '晨星新闻', 'MEDIA', 'http://localhost:8080/news-site', '程知远', 'partner@morningnews.demo', 'ak_news_b83e4c1a90d7', 'sk_news_6d2b9f4a1c7e3b805f9d2a6c4e8b1f73', 0.8000, 'ACTIVE', DATE_SUB(NOW(), INTERVAL 40 DAY), DATE_SUB(NOW(), INTERVAL 40 DAY)),
(3, 'MEDIA_FLASH', '闪光微博', 'MEDIA', 'http://localhost:8080/feed-site', '苏闪', 'partner@flash.demo', 'ak_flash_5e9d2f7b1c64', 'sk_flash_9a4c2e7d1f6b3a805c2e9d4f7a1b6c83', 0.8000, 'ACTIVE', DATE_SUB(NOW(), INTERVAL 40 DAY), DATE_SUB(NOW(), INTERVAL 40 DAY)),
(4, 'MEDIA_SCREEN', '映界视频', 'MEDIA', 'http://localhost:8080/video-site', '林映', 'partner@screen.demo', 'ak_video_2f8c6a1d4e9b', 'sk_video_7c3e9a2d5f1b8c406a2d9f5e1c7b3e84', 0.8000, 'ACTIVE', DATE_SUB(NOW(), INTERVAL 40 DAY), DATE_SUB(NOW(), INTERVAL 40 DAY));

-- 平台账号：密码均为演示密码，使用 PBKDF2-HMAC-SHA256 加盐存储
-- admin / admin123；四个投放商 / merchant123；三个媒体合作方 / pub123
INSERT INTO platform_user (id, username, password_hash, display_name, role, member_id, merchant_id, merchant_name, email, status, created_at) VALUES
(1, 'admin', 'pbkdf2$120000$490e8b732bcde9ef104b2c6a7fdd27a5$c7df94f627365aaccbd9eb0abda776f55273d7712659fafd69273fbeb7692ec2', '平台管理员', 'ADMIN', NULL, NULL, NULL, 'admin@adpulse.demo', 'ACTIVE', DATE_SUB(NOW(), INTERVAL 60 DAY)),
(2, 'xingye', 'pbkdf2$120000$5d50ac5d4bf6c30cc3d9296c83290b19$a8433a8132832876d3f808e200b5104032a558670165ea9941fcf89cd5684bee', '星野数码', 'ADVERTISER', 1, 1, '星野数码旗舰店', 'xingye@starmall.demo', 'ACTIVE', DATE_SUB(NOW(), INTERVAL 45 DAY)),
(3, 'shancha', 'pbkdf2$120000$508f9c4c1f7586112b44c8a32db7121c$a37ed36d1faa4959dd66411f3b4106d06477689797657e1700989fbe0729e1cc', '山茶集', 'ADVERTISER', 1, 2, '山茶集美妆旗舰店', 'shancha@starmall.demo', 'ACTIVE', DATE_SUB(NOW(), INTERVAL 45 DAY)),
(4, 'chenxing', 'pbkdf2$120000$630798fa6bd0a68915daf6f92db9c2c8$2d2d81db4f96f360e4da873b9a6fa737d0fcc75444f172c327e8e762c530f98f', '晨醒咖啡', 'ADVERTISER', 1, 3, '晨醒咖啡官方店', 'chenxing@starmall.demo', 'ACTIVE', DATE_SUB(NOW(), INTERVAL 45 DAY)),
(5, 'zhufeng', 'pbkdf2$120000$8dd946dcf3ef528ef44cf47060be1965$4238e71a7cef332a256570e029f506cfa407ce11c457184d4c891187f77aba77', '逐风运动', 'ADVERTISER', 1, 4, '逐风运动旗舰店', 'zhufeng@starmall.demo', 'ACTIVE', DATE_SUB(NOW(), INTERVAL 45 DAY)),
(6, 'pub_news', 'pbkdf2$120000$e8aa4efedd8f64e2fd92686e9a46ff68$007ad654f201e02af50f7e7869747f7fc7b535dde68bbeb4cfb5be1416626f82', '晨星新闻', 'SLOT_PROVIDER', 2, NULL, NULL, 'partner@morningnews.demo', 'ACTIVE', DATE_SUB(NOW(), INTERVAL 40 DAY)),
(7, 'pub_feed', 'pbkdf2$120000$04154e7e5f70a468421de0ee6f70593c$1391752e83ba7d4de9ce5a10a02468533d71132ef2214a6694cfe727a9be7994', '闪光微博', 'SLOT_PROVIDER', 3, NULL, NULL, 'partner@flash.demo', 'ACTIVE', DATE_SUB(NOW(), INTERVAL 40 DAY)),
(8, 'pub_video', 'pbkdf2$120000$12402e40a8743b629d98829e0f0a98f1$5955b4fbc5cbc58ef384968e4de1b813c915b8a7daaf2a5d642f47f58042cca3', '映界视频', 'SLOT_PROVIDER', 4, NULL, NULL, 'partner@screen.demo', 'ACTIVE', DATE_SUB(NOW(), INTERVAL 40 DAY));

INSERT INTO ad_slot (id, member_id, slot_code, name, format, width, height, floor_price, description, status, created_at, updated_at) VALUES
(1, 2, 'news_top_banner', '首页顶部通栏', 'BANNER', 1200, 160, 30.00, '新闻首页首屏顶部横幅，适合品牌大图曝光', 'ENABLED', DATE_SUB(NOW(), INTERVAL 40 DAY), DATE_SUB(NOW(), INTERVAL 40 DAY)),
(2, 2, 'news_sidebar', '文章页侧边栏', 'BANNER', 360, 280, 20.00, '文章详情页右侧栏，适合商品卡片', 'ENABLED', DATE_SUB(NOW(), INTERVAL 40 DAY), DATE_SUB(NOW(), INTERVAL 40 DAY)),
(3, 3, 'feed_inline', '信息流广告位', 'FEED', 720, 420, 15.00, '热门信息流中的原生广告卡片', 'ENABLED', DATE_SUB(NOW(), INTERVAL 40 DAY), DATE_SUB(NOW(), INTERVAL 40 DAY)),
(4, 4, 'video_preroll', '视频前贴片', 'VIDEO', 720, 1280, 25.00, '视频播放前的精准前贴片广告', 'ENABLED', DATE_SUB(NOW(), INTERVAL 40 DAY), DATE_SUB(NOW(), INTERVAL 40 DAY));

INSERT INTO ad_campaign (id, member_id, merchant_id, advertiser_id, source, name, product_id, product_name, category, budget_total, budget_spent, billing_model, bid_amount, status, audit_remark, submitted_at, reviewed_by, reviewed_at, launched_at, created_at, updated_at) VALUES
(1, 1, 1, 2, 'ECOMMERCE', '星野 X1 影像旗舰上市', '1', '星野 X1 旗舰手机', '数码', 5000.0000, 0, 'CPM', 60.0000, 'ACTIVE', '素材信息完整，审核通过', DATE_SUB(NOW(), INTERVAL 6 DAY), 1, DATE_SUB(NOW(), INTERVAL 5 DAY), DATE_SUB(NOW(), INTERVAL 5 DAY), DATE_SUB(NOW(), INTERVAL 6 DAY), DATE_SUB(NOW(), INTERVAL 5 DAY)),
(2, 1, 1, 2, 'ECOMMERCE', '云感降噪耳机逍遥季', '3', '云感 Pro 降噪耳机', '数码', 3000.0000, 0, 'CPC', 1.5000, 'ACTIVE', '审核通过', DATE_SUB(NOW(), INTERVAL 6 DAY), 1, DATE_SUB(NOW(), INTERVAL 5 DAY), DATE_SUB(NOW(), INTERVAL 5 DAY), DATE_SUB(NOW(), INTERVAL 6 DAY), DATE_SUB(NOW(), INTERVAL 5 DAY)),
(3, 1, 2, 3, 'ECOMMERCE', '山茶精华修护液换季焕新', '5', '山茶精华修护液', '美妆', 4000.0000, 0, 'CPM', 70.0000, 'ACTIVE', '审核通过', DATE_SUB(NOW(), INTERVAL 5 DAY), 1, DATE_SUB(NOW(), INTERVAL 4 DAY), DATE_SUB(NOW(), INTERVAL 4 DAY), DATE_SUB(NOW(), INTERVAL 5 DAY), DATE_SUB(NOW(), INTERVAL 4 DAY)),
(4, 1, 3, 4, 'ECOMMERCE', '晨醒冷萃咖啡提神计划', '8', '晨醒冷萃咖啡液', '食品', 2500.0000, 0, 'CPC', 1.2000, 'ACTIVE', '审核通过', DATE_SUB(NOW(), INTERVAL 5 DAY), 1, DATE_SUB(NOW(), INTERVAL 4 DAY), DATE_SUB(NOW(), INTERVAL 4 DAY), DATE_SUB(NOW(), INTERVAL 5 DAY), DATE_SUB(NOW(), INTERVAL 4 DAY)),
(5, 1, 4, 5, 'ECOMMERCE', '逐风轻跃跑鞋新品', '10', '逐风轻跃跑鞋', '运动', 3600.0000, 0, 'CPC', 1.6000, 'ACTIVE', '审核通过', DATE_SUB(NOW(), INTERVAL 4 DAY), 1, DATE_SUB(NOW(), INTERVAL 40 HOUR), DATE_SUB(NOW(), INTERVAL 38 HOUR), DATE_SUB(NOW(), INTERVAL 4 DAY), DATE_SUB(NOW(), INTERVAL 40 HOUR)),
(6, 1, 1, 2, 'ECOMMERCE', '星野 Air 轻薄本开学季', '2', '星野 Air 轻薄笔记本', '数码', 6000.0000, 0, 'CPM', 50.0000, 'PENDING', NULL, DATE_SUB(NOW(), INTERVAL 2 HOUR), NULL, NULL, NULL, DATE_SUB(NOW(), INTERVAL 2 HOUR), DATE_SUB(NOW(), INTERVAL 2 HOUR)),
(7, 1, 2, 3, 'ECOMMERCE', '奶油肌气垫新品首发', '6', '山茶奶油肌气垫', '美妆', 3200.0000, 0, 'CPC', 1.8000, 'PENDING', NULL, DATE_SUB(NOW(), INTERVAL 5 HOUR), NULL, NULL, NULL, DATE_SUB(NOW(), INTERVAL 5 HOUR), DATE_SUB(NOW(), INTERVAL 5 HOUR)),
(8, 1, 3, 4, 'ECOMMERCE', '晨醒挂耳咖啡礼盒', '9', '晨醒挂耳咖啡礼盒', '食品', 2000.0000, 0, 'CPC', 1.1000, 'REJECTED', '素材主图不够清晰，请更换为礼盒实拍图后重新提交。', DATE_SUB(NOW(), INTERVAL 2 DAY), 1, DATE_SUB(NOW(), INTERVAL 1 DAY), NULL, DATE_SUB(NOW(), INTERVAL 2 DAY), DATE_SUB(NOW(), INTERVAL 1 DAY)),
(9, 1, 1, 2, 'ECOMMERCE', '星野 Watch S 运动健康季', '4', '星野 Watch S 智能手表', '数码', 4500.0000, 0, 'CPM', 55.0000, 'APPROVED', '审核通过，等待投放商启动', DATE_SUB(NOW(), INTERVAL 1 DAY), 1, DATE_SUB(NOW(), INTERVAL 3 HOUR), NULL, DATE_SUB(NOW(), INTERVAL 1 DAY), DATE_SUB(NOW(), INTERVAL 3 HOUR));

INSERT INTO ad_creative (id, campaign_id, title, subtitle, image_url, landing_url, created_at, updated_at) VALUES
(1, 1, '星野 X1 影像旗舰 · 夜景也清晰', '2 亿像素主摄 · 5500mAh 长续航 · 24 期免息', '/ecommerce/assets/img/products/phone.svg', '/ecommerce/product?id=1', DATE_SUB(NOW(), INTERVAL 6 DAY), DATE_SUB(NOW(), INTERVAL 6 DAY)),
(2, 2, '云感 Pro 降噪耳机 · 一戴入静', '48dB 深度降噪，把通勤路变成安静角落', '/ecommerce/assets/img/products/headphones.svg', '/ecommerce/product?id=3', DATE_SUB(NOW(), INTERVAL 6 DAY), DATE_SUB(NOW(), INTERVAL 6 DAY)),
(3, 3, '山茶精华修护液 · 7 天稳住屏障', '换季不泛红，敏感肌也能安心修护', '/ecommerce/assets/img/products/skincare.svg', '/ecommerce/product?id=5', DATE_SUB(NOW(), INTERVAL 5 DAY), DATE_SUB(NOW(), INTERVAL 5 DAY)),
(4, 4, '晨醒冷萃咖啡液 · 3 秒一杯清醒', '0 糖 0 脂，冷萃 12 小时，冰水即溶', '/ecommerce/assets/img/products/coffee.svg', '/ecommerce/product?id=8', DATE_SUB(NOW(), INTERVAL 5 DAY), DATE_SUB(NOW(), INTERVAL 5 DAY)),
(5, 5, '轻跃跑鞋 · 把每一步跑成风', '单只仅 198g，回弹推进，轻盈开跑', '/ecommerce/assets/img/products/shoes.svg', '/ecommerce/product?id=10', DATE_SUB(NOW(), INTERVAL 4 DAY), DATE_SUB(NOW(), INTERVAL 4 DAY)),
(6, 6, '星野 Air 轻薄本 · 轻装出发', '1.09kg 全金属机身，2.8K 高刷屏，学习办公都从容', '/ecommerce/assets/img/products/laptop.svg', '/ecommerce/product?id=2', DATE_SUB(NOW(), INTERVAL 2 HOUR), DATE_SUB(NOW(), INTERVAL 2 HOUR)),
(7, 7, '奶油肌气垫 · 像天生好皮肤', '轻拍即融，遮瑕不假面，持妆 12 小时', '/ecommerce/assets/img/products/cushion.svg', '/ecommerce/product?id=6', DATE_SUB(NOW(), INTERVAL 5 HOUR), DATE_SUB(NOW(), INTERVAL 5 HOUR)),
(8, 8, '晨醒挂耳咖啡礼盒 · 把咖啡馆装进口袋', '五种产地风味，一盒喝遍世界', '/ecommerce/assets/img/products/coffee-gift.svg', '/ecommerce/product?id=9', DATE_SUB(NOW(), INTERVAL 2 DAY), DATE_SUB(NOW(), INTERVAL 2 DAY)),
(9, 9, '星野 Watch S · 把健康戴在腕上', '双频 GPS · 血氧心率监测 · 14 天续航', '/ecommerce/assets/img/products/watch.svg', '/ecommerce/product?id=4', DATE_SUB(NOW(), INTERVAL 1 DAY), DATE_SUB(NOW(), INTERVAL 1 DAY));

INSERT INTO campaign_audit (campaign_id, admin_id, action, remark, created_at) VALUES
(1, 1, 'APPROVED', '素材信息完整，审核通过', DATE_SUB(NOW(), INTERVAL 5 DAY)),
(2, 1, 'APPROVED', '审核通过', DATE_SUB(NOW(), INTERVAL 5 DAY)),
(3, 1, 'APPROVED', '审核通过', DATE_SUB(NOW(), INTERVAL 4 DAY)),
(4, 1, 'APPROVED', '审核通过', DATE_SUB(NOW(), INTERVAL 4 DAY)),
(5, 1, 'APPROVED', '审核通过', DATE_SUB(NOW(), INTERVAL 40 HOUR)),
(8, 1, 'REJECTED', '素材主图不够清晰，请更换为礼盒实拍图后重新提交。', DATE_SUB(NOW(), INTERVAL 1 DAY)),
(9, 1, 'APPROVED', '审核通过，等待投放商启动', DATE_SUB(NOW(), INTERVAL 3 HOUR));

-- 预置电商用户行为（平台侧），后续由电商网站实时追加
INSERT INTO user_behavior (event_id, user_key, member_id, product_id, product_name, category, event_type, weight, occurred_at, received_at) VALUES
('seed-evt-lin-001', 'u_demo_lin', 1, '1', '星野 X1 旗舰手机', '数码', 'VIEW', 1.00, DATE_SUB(NOW(), INTERVAL 2 HOUR), DATE_SUB(NOW(), INTERVAL 2 HOUR)),
('seed-evt-lin-002', 'u_demo_lin', 1, '2', '星野 Air 轻薄笔记本', '数码', 'VIEW', 1.00, DATE_SUB(NOW(), INTERVAL 3 HOUR), DATE_SUB(NOW(), INTERVAL 3 HOUR)),
('seed-evt-lin-003', 'u_demo_lin', 1, '3', '云感 Pro 降噪耳机', '数码', 'VIEW', 1.00, DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 1 HOUR)),
('seed-evt-lin-004', 'u_demo_lin', 1, '1', '星野 X1 旗舰手机', '数码', 'FAVORITE', 2.00, DATE_SUB(NOW(), INTERVAL 2 HOUR), DATE_SUB(NOW(), INTERVAL 2 HOUR)),
('seed-evt-lin-005', 'u_demo_lin', 1, '3', '云感 Pro 降噪耳机', '数码', 'CART', 3.00, DATE_SUB(NOW(), INTERVAL 1 HOUR), DATE_SUB(NOW(), INTERVAL 1 HOUR)),
('seed-evt-lin-006', 'u_demo_lin', 1, '10', '逐风轻跃跑鞋', '运动', 'VIEW', 1.00, DATE_SUB(NOW(), INTERVAL 4 HOUR), DATE_SUB(NOW(), INTERVAL 4 HOUR)),
('seed-evt-chen-001', 'u_demo_chen', 1, '5', '山茶精华修护液', '美妆', 'VIEW', 1.00, DATE_SUB(NOW(), INTERVAL 5 HOUR), DATE_SUB(NOW(), INTERVAL 5 HOUR)),
('seed-evt-chen-002', 'u_demo_chen', 1, '5', '山茶精华修护液', '美妆', 'FAVORITE', 2.00, DATE_SUB(NOW(), INTERVAL 5 HOUR), DATE_SUB(NOW(), INTERVAL 5 HOUR)),
('seed-evt-chen-003', 'u_demo_chen', 1, '5', '山茶精华修护液', '美妆', 'CART', 3.00, DATE_SUB(NOW(), INTERVAL 4 HOUR), DATE_SUB(NOW(), INTERVAL 4 HOUR)),
('seed-evt-chen-004', 'u_demo_chen', 1, '8', '晨醒冷萃咖啡液', '食品', 'VIEW', 1.00, DATE_SUB(NOW(), INTERVAL 2 HOUR), DATE_SUB(NOW(), INTERVAL 2 HOUR));

-- 从行为聚合兴趣档案：浏览 1 / 搜索 0.5 / 收藏 2 / 加购 3 / 购买 5
INSERT INTO user_interest (user_key, category, weight, event_count, updated_at)
SELECT user_key, category, ROUND(SUM(weight), 2), COUNT(*), MAX(occurred_at)
FROM user_behavior
GROUP BY user_key, category;

-- 预置请求 / 曝光 / 点击 / 计费流水（近 6 天）见下节，由脚本生成后追加

-- =====================================================================
-- 预置近 6 天广告请求、曝光、点击与计费流水（用于报表与结算演示）
-- CPM 按每次曝光计费，CPC 按每次点击计费；非计费事件也生成金额为 0 的流水
-- =====================================================================
INSERT INTO ad_request (request_id, member_id, slot_id, user_key, served_campaign_ids, profile_snapshot, context, ip, user_agent, created_at) VALUES
('seed-req-0001', 2, 1, 'u_demo_lin', '[1]', '数码:8.0, 运动:1.0', 'seed-history', '203.0.113.236', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 8137 MINUTE)),
('seed-req-0002', 3, 3, 'u_demo_lin', '[1]', '数码:8.0, 运动:1.0', 'seed-history', '203.0.113.25', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 3153 MINUTE)),
('seed-req-0003', 4, 4, 'u_demo_lin', '[1]', '数码:8.0, 运动:1.0', 'seed-history', '203.0.113.57', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 8523 MINUTE)),
('seed-req-0004', 2, 2, 'u_demo_lin', '[1]', '数码:8.0, 运动:1.0', 'seed-history', '203.0.113.135', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 7867 MINUTE)),
('seed-req-0005', 2, 1, 'u_demo_lin', '[1]', '数码:8.0, 运动:1.0', 'seed-history', '203.0.113.166', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 2536 MINUTE)),
('seed-req-0006', 3, 3, 'u_demo_lin', '[1]', '数码:8.0, 运动:1.0', 'seed-history', '203.0.113.26', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 6340 MINUTE)),
('seed-req-0007', 4, 4, 'u_demo_lin', '[1]', '数码:8.0, 运动:1.0', 'seed-history', '203.0.113.89', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 2745 MINUTE)),
('seed-req-0008', 2, 2, 'u_demo_lin', '[1]', '数码:8.0, 运动:1.0', 'seed-history', '203.0.113.170', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 2716 MINUTE)),
('seed-req-0009', 2, 1, 'u_demo_lin', '[1]', '数码:8.0, 运动:1.0', 'seed-history', '203.0.113.61', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 7912 MINUTE)),
('seed-req-0010', 3, 3, 'u_demo_lin', '[1]', '数码:8.0, 运动:1.0', 'seed-history', '203.0.113.217', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 1573 MINUTE)),
('seed-req-0011', 4, 4, 'u_demo_lin', '[1]', '数码:8.0, 运动:1.0', 'seed-history', '203.0.113.111', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 791 MINUTE)),
('seed-req-0012', 2, 2, 'u_demo_lin', '[1]', '数码:8.0, 运动:1.0', 'seed-history', '203.0.113.60', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 1668 MINUTE)),
('seed-req-0013', 2, 1, 'u_demo_lin', '[1]', '数码:8.0, 运动:1.0', 'seed-history', '203.0.113.240', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 2918 MINUTE)),
('seed-req-0014', 3, 3, 'u_demo_lin', '[1]', '数码:8.0, 运动:1.0', 'seed-history', '203.0.113.189', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 1973 MINUTE)),
('seed-req-0015', 4, 4, 'u_demo_lin', '[1]', '数码:8.0, 运动:1.0', 'seed-history', '203.0.113.169', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 2611 MINUTE)),
('seed-req-0016', 2, 2, 'u_demo_lin', '[1]', '数码:8.0, 运动:1.0', 'seed-history', '203.0.113.215', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 7846 MINUTE)),
('seed-req-0017', 2, 1, 'u_demo_lin', '[1]', '数码:8.0, 运动:1.0', 'seed-history', '203.0.113.219', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 5262 MINUTE)),
('seed-req-0018', 3, 3, 'u_demo_lin', '[1]', '数码:8.0, 运动:1.0', 'seed-history', '203.0.113.192', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 4434 MINUTE)),
('seed-req-0019', 4, 4, 'u_demo_lin', '[1]', '数码:8.0, 运动:1.0', 'seed-history', '203.0.113.20', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 1770 MINUTE)),
('seed-req-0020', 2, 2, 'u_demo_lin', '[1]', '数码:8.0, 运动:1.0', 'seed-history', '203.0.113.146', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 534 MINUTE));
INSERT INTO ad_request (request_id, member_id, slot_id, user_key, served_campaign_ids, profile_snapshot, context, ip, user_agent, created_at) VALUES
('seed-req-0021', 2, 1, 'u_demo_lin', '[1]', '数码:8.0, 运动:1.0', 'seed-history', '203.0.113.11', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 109 MINUTE)),
('seed-req-0022', 3, 3, 'u_demo_lin', '[1]', '数码:8.0, 运动:1.0', 'seed-history', '203.0.113.250', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 231 MINUTE)),
('seed-req-0023', 4, 4, 'u_demo_lin', '[1]', '数码:8.0, 运动:1.0', 'seed-history', '203.0.113.30', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 8293 MINUTE)),
('seed-req-0024', 2, 2, 'u_demo_lin', '[1]', '数码:8.0, 运动:1.0', 'seed-history', '203.0.113.189', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 2007 MINUTE)),
('seed-req-0025', 3, 3, 'u_demo_lin', '[2]', '数码:8.0, 运动:1.0', 'seed-history', '203.0.113.144', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 1363 MINUTE)),
('seed-req-0026', 4, 4, 'u_demo_lin', '[2]', '数码:8.0, 运动:1.0', 'seed-history', '203.0.113.122', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 8422 MINUTE)),
('seed-req-0027', 2, 2, 'u_demo_lin', '[2]', '数码:8.0, 运动:1.0', 'seed-history', '203.0.113.248', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 7012 MINUTE)),
('seed-req-0028', 2, 1, 'u_demo_lin', '[2]', '数码:8.0, 运动:1.0', 'seed-history', '203.0.113.99', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 3781 MINUTE)),
('seed-req-0029', 3, 3, 'u_demo_lin', '[2]', '数码:8.0, 运动:1.0', 'seed-history', '203.0.113.244', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 3330 MINUTE)),
('seed-req-0030', 4, 4, 'u_demo_lin', '[2]', '数码:8.0, 运动:1.0', 'seed-history', '203.0.113.147', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 6934 MINUTE)),
('seed-req-0031', 2, 2, 'u_demo_lin', '[2]', '数码:8.0, 运动:1.0', 'seed-history', '203.0.113.19', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 761 MINUTE)),
('seed-req-0032', 2, 1, 'u_demo_lin', '[2]', '数码:8.0, 运动:1.0', 'seed-history', '203.0.113.44', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 581 MINUTE)),
('seed-req-0033', 3, 3, 'u_demo_lin', '[2]', '数码:8.0, 运动:1.0', 'seed-history', '203.0.113.14', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 283 MINUTE)),
('seed-req-0034', 4, 4, 'u_demo_lin', '[2]', '数码:8.0, 运动:1.0', 'seed-history', '203.0.113.130', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 8447 MINUTE)),
('seed-req-0035', 2, 2, 'u_demo_lin', '[2]', '数码:8.0, 运动:1.0', 'seed-history', '203.0.113.49', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 4969 MINUTE)),
('seed-req-0036', 2, 1, 'u_demo_lin', '[2]', '数码:8.0, 运动:1.0', 'seed-history', '203.0.113.123', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 8600 MINUTE)),
('seed-req-0037', 3, 3, 'u_demo_lin', '[2]', '数码:8.0, 运动:1.0', 'seed-history', '203.0.113.28', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 7664 MINUTE)),
('seed-req-0038', 4, 4, 'u_demo_lin', '[2]', '数码:8.0, 运动:1.0', 'seed-history', '203.0.113.12', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 1515 MINUTE)),
('seed-req-0039', 2, 2, 'u_demo_lin', '[2]', '数码:8.0, 运动:1.0', 'seed-history', '203.0.113.189', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 8279 MINUTE)),
('seed-req-0040', 2, 1, 'u_demo_lin', '[2]', '数码:8.0, 运动:1.0', 'seed-history', '203.0.113.128', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 423 MINUTE));
INSERT INTO ad_request (request_id, member_id, slot_id, user_key, served_campaign_ids, profile_snapshot, context, ip, user_agent, created_at) VALUES
('seed-req-0041', 3, 3, 'u_demo_lin', '[2]', '数码:8.0, 运动:1.0', 'seed-history', '203.0.113.117', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 71 MINUTE)),
('seed-req-0042', 4, 4, 'u_demo_lin', '[2]', '数码:8.0, 运动:1.0', 'seed-history', '203.0.113.103', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 7605 MINUTE)),
('seed-req-0043', 4, 4, 'u_demo_chen', '[3]', '美妆:6.0, 食品:1.0', 'seed-history', '203.0.113.18', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 2383 MINUTE)),
('seed-req-0044', 2, 2, 'u_demo_chen', '[3]', '美妆:6.0, 食品:1.0', 'seed-history', '203.0.113.154', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 6202 MINUTE)),
('seed-req-0045', 2, 1, 'u_demo_chen', '[3]', '美妆:6.0, 食品:1.0', 'seed-history', '203.0.113.101', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 7447 MINUTE)),
('seed-req-0046', 3, 3, 'u_demo_chen', '[3]', '美妆:6.0, 食品:1.0', 'seed-history', '203.0.113.50', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 1578 MINUTE)),
('seed-req-0047', 4, 4, 'u_demo_chen', '[3]', '美妆:6.0, 食品:1.0', 'seed-history', '203.0.113.110', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 275 MINUTE)),
('seed-req-0048', 2, 2, 'u_demo_chen', '[3]', '美妆:6.0, 食品:1.0', 'seed-history', '203.0.113.171', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 1518 MINUTE)),
('seed-req-0049', 2, 1, 'u_demo_chen', '[3]', '美妆:6.0, 食品:1.0', 'seed-history', '203.0.113.98', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 3095 MINUTE)),
('seed-req-0050', 3, 3, 'u_demo_chen', '[3]', '美妆:6.0, 食品:1.0', 'seed-history', '203.0.113.246', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 3429 MINUTE)),
('seed-req-0051', 4, 4, 'u_demo_chen', '[3]', '美妆:6.0, 食品:1.0', 'seed-history', '203.0.113.215', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 181 MINUTE)),
('seed-req-0052', 2, 2, 'u_demo_chen', '[3]', '美妆:6.0, 食品:1.0', 'seed-history', '203.0.113.37', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 5276 MINUTE)),
('seed-req-0053', 2, 1, 'u_demo_chen', '[3]', '美妆:6.0, 食品:1.0', 'seed-history', '203.0.113.167', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 4539 MINUTE)),
('seed-req-0054', 3, 3, 'u_demo_chen', '[3]', '美妆:6.0, 食品:1.0', 'seed-history', '203.0.113.131', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 3406 MINUTE)),
('seed-req-0055', 4, 4, 'u_demo_chen', '[3]', '美妆:6.0, 食品:1.0', 'seed-history', '203.0.113.209', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 3020 MINUTE)),
('seed-req-0056', 2, 2, 'u_demo_chen', '[3]', '美妆:6.0, 食品:1.0', 'seed-history', '203.0.113.61', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 2247 MINUTE)),
('seed-req-0057', 2, 1, 'u_demo_chen', '[3]', '美妆:6.0, 食品:1.0', 'seed-history', '203.0.113.102', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 3417 MINUTE)),
('seed-req-0058', 3, 3, 'u_demo_chen', '[3]', '美妆:6.0, 食品:1.0', 'seed-history', '203.0.113.24', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 5532 MINUTE)),
('seed-req-0059', 2, 2, 'u_demo_chen', '[4]', '美妆:6.0, 食品:1.0', 'seed-history', '203.0.113.178', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 4115 MINUTE)),
('seed-req-0060', 2, 1, 'u_demo_chen', '[4]', '美妆:6.0, 食品:1.0', 'seed-history', '203.0.113.197', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 5597 MINUTE));
INSERT INTO ad_request (request_id, member_id, slot_id, user_key, served_campaign_ids, profile_snapshot, context, ip, user_agent, created_at) VALUES
('seed-req-0061', 3, 3, 'u_demo_chen', '[4]', '美妆:6.0, 食品:1.0', 'seed-history', '203.0.113.230', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 4538 MINUTE)),
('seed-req-0062', 4, 4, 'u_demo_chen', '[4]', '美妆:6.0, 食品:1.0', 'seed-history', '203.0.113.232', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 7783 MINUTE)),
('seed-req-0063', 2, 2, 'u_demo_chen', '[4]', '美妆:6.0, 食品:1.0', 'seed-history', '203.0.113.96', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 7557 MINUTE)),
('seed-req-0064', 2, 1, 'u_demo_chen', '[4]', '美妆:6.0, 食品:1.0', 'seed-history', '203.0.113.203', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 4044 MINUTE)),
('seed-req-0065', 3, 3, 'u_demo_chen', '[4]', '美妆:6.0, 食品:1.0', 'seed-history', '203.0.113.133', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 4552 MINUTE)),
('seed-req-0066', 4, 4, 'u_demo_chen', '[4]', '美妆:6.0, 食品:1.0', 'seed-history', '203.0.113.178', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 4384 MINUTE)),
('seed-req-0067', 2, 2, 'u_demo_chen', '[4]', '美妆:6.0, 食品:1.0', 'seed-history', '203.0.113.111', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 1255 MINUTE)),
('seed-req-0068', 2, 1, 'u_demo_chen', '[4]', '美妆:6.0, 食品:1.0', 'seed-history', '203.0.113.210', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 7251 MINUTE)),
('seed-req-0069', 3, 3, 'u_demo_chen', '[4]', '美妆:6.0, 食品:1.0', 'seed-history', '203.0.113.106', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 5206 MINUTE)),
('seed-req-0070', 4, 4, 'u_demo_chen', '[4]', '美妆:6.0, 食品:1.0', 'seed-history', '203.0.113.92', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 4031 MINUTE)),
('seed-req-0071', 2, 1, 'u_demo_lin', '[5]', '数码:8.0, 运动:1.0', 'seed-history', '203.0.113.72', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 2116 MINUTE)),
('seed-req-0072', 3, 3, 'u_demo_lin', '[5]', '数码:8.0, 运动:1.0', 'seed-history', '203.0.113.23', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 1306 MINUTE)),
('seed-req-0073', 4, 4, 'u_demo_lin', '[5]', '数码:8.0, 运动:1.0', 'seed-history', '203.0.113.20', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 5230 MINUTE)),
('seed-req-0074', 2, 2, 'u_demo_lin', '[5]', '数码:8.0, 运动:1.0', 'seed-history', '203.0.113.189', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 7090 MINUTE)),
('seed-req-0075', 2, 1, 'u_demo_lin', '[5]', '数码:8.0, 运动:1.0', 'seed-history', '203.0.113.20', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 1002 MINUTE)),
('seed-req-0076', 3, 3, 'u_demo_lin', '[5]', '数码:8.0, 运动:1.0', 'seed-history', '203.0.113.55', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 2547 MINUTE)),
('seed-req-0077', 4, 4, 'u_demo_lin', '[5]', '数码:8.0, 运动:1.0', 'seed-history', '203.0.113.213', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 7457 MINUTE)),
('seed-req-0078', 2, 2, 'u_demo_lin', '[5]', '数码:8.0, 运动:1.0', 'seed-history', '203.0.113.49', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 4053 MINUTE)),
('seed-req-0079', 2, 1, 'u_demo_lin', '[5]', '数码:8.0, 运动:1.0', 'seed-history', '203.0.113.86', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 3277 MINUTE)),
('seed-req-0080', 3, 3, 'u_demo_lin', '[5]', '数码:8.0, 运动:1.0', 'seed-history', '203.0.113.57', 'SeedData/1.0', DATE_SUB(NOW(), INTERVAL 8238 MINUTE));
INSERT INTO ad_impression (event_id, request_id, campaign_id, slot_id, member_id, user_key, event_time, created_at) VALUES
('seed-imp-0001', 'seed-req-0001', 1, 1, 2, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 8137 MINUTE), DATE_SUB(NOW(), INTERVAL 8137 MINUTE)),
('seed-imp-0002', 'seed-req-0002', 1, 3, 3, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 3153 MINUTE), DATE_SUB(NOW(), INTERVAL 3153 MINUTE)),
('seed-imp-0003', 'seed-req-0003', 1, 4, 4, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 8523 MINUTE), DATE_SUB(NOW(), INTERVAL 8523 MINUTE)),
('seed-imp-0004', 'seed-req-0004', 1, 2, 2, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 7867 MINUTE), DATE_SUB(NOW(), INTERVAL 7867 MINUTE)),
('seed-imp-0005', 'seed-req-0005', 1, 1, 2, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 2536 MINUTE), DATE_SUB(NOW(), INTERVAL 2536 MINUTE)),
('seed-imp-0006', 'seed-req-0006', 1, 3, 3, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 6340 MINUTE), DATE_SUB(NOW(), INTERVAL 6340 MINUTE)),
('seed-imp-0007', 'seed-req-0007', 1, 4, 4, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 2745 MINUTE), DATE_SUB(NOW(), INTERVAL 2745 MINUTE)),
('seed-imp-0008', 'seed-req-0008', 1, 2, 2, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 2716 MINUTE), DATE_SUB(NOW(), INTERVAL 2716 MINUTE)),
('seed-imp-0009', 'seed-req-0009', 1, 1, 2, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 7912 MINUTE), DATE_SUB(NOW(), INTERVAL 7912 MINUTE)),
('seed-imp-0010', 'seed-req-0010', 1, 3, 3, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 1573 MINUTE), DATE_SUB(NOW(), INTERVAL 1573 MINUTE)),
('seed-imp-0011', 'seed-req-0011', 1, 4, 4, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 791 MINUTE), DATE_SUB(NOW(), INTERVAL 791 MINUTE)),
('seed-imp-0012', 'seed-req-0012', 1, 2, 2, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 1668 MINUTE), DATE_SUB(NOW(), INTERVAL 1668 MINUTE)),
('seed-imp-0013', 'seed-req-0013', 1, 1, 2, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 2918 MINUTE), DATE_SUB(NOW(), INTERVAL 2918 MINUTE)),
('seed-imp-0014', 'seed-req-0014', 1, 3, 3, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 1973 MINUTE), DATE_SUB(NOW(), INTERVAL 1973 MINUTE)),
('seed-imp-0015', 'seed-req-0015', 1, 4, 4, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 2611 MINUTE), DATE_SUB(NOW(), INTERVAL 2611 MINUTE)),
('seed-imp-0016', 'seed-req-0016', 1, 2, 2, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 7846 MINUTE), DATE_SUB(NOW(), INTERVAL 7846 MINUTE)),
('seed-imp-0017', 'seed-req-0017', 1, 1, 2, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 5262 MINUTE), DATE_SUB(NOW(), INTERVAL 5262 MINUTE)),
('seed-imp-0018', 'seed-req-0018', 1, 3, 3, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 4434 MINUTE), DATE_SUB(NOW(), INTERVAL 4434 MINUTE)),
('seed-imp-0019', 'seed-req-0019', 1, 4, 4, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 1770 MINUTE), DATE_SUB(NOW(), INTERVAL 1770 MINUTE)),
('seed-imp-0020', 'seed-req-0020', 1, 2, 2, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 534 MINUTE), DATE_SUB(NOW(), INTERVAL 534 MINUTE));
INSERT INTO ad_impression (event_id, request_id, campaign_id, slot_id, member_id, user_key, event_time, created_at) VALUES
('seed-imp-0021', 'seed-req-0021', 1, 1, 2, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 109 MINUTE), DATE_SUB(NOW(), INTERVAL 109 MINUTE)),
('seed-imp-0022', 'seed-req-0022', 1, 3, 3, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 231 MINUTE), DATE_SUB(NOW(), INTERVAL 231 MINUTE)),
('seed-imp-0023', 'seed-req-0023', 1, 4, 4, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 8293 MINUTE), DATE_SUB(NOW(), INTERVAL 8293 MINUTE)),
('seed-imp-0024', 'seed-req-0024', 1, 2, 2, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 2007 MINUTE), DATE_SUB(NOW(), INTERVAL 2007 MINUTE)),
('seed-imp-0025', 'seed-req-0025', 2, 3, 3, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 1363 MINUTE), DATE_SUB(NOW(), INTERVAL 1363 MINUTE)),
('seed-imp-0026', 'seed-req-0026', 2, 4, 4, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 8422 MINUTE), DATE_SUB(NOW(), INTERVAL 8422 MINUTE)),
('seed-imp-0027', 'seed-req-0027', 2, 2, 2, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 7012 MINUTE), DATE_SUB(NOW(), INTERVAL 7012 MINUTE)),
('seed-imp-0028', 'seed-req-0028', 2, 1, 2, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 3781 MINUTE), DATE_SUB(NOW(), INTERVAL 3781 MINUTE)),
('seed-imp-0029', 'seed-req-0029', 2, 3, 3, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 3330 MINUTE), DATE_SUB(NOW(), INTERVAL 3330 MINUTE)),
('seed-imp-0030', 'seed-req-0030', 2, 4, 4, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 6934 MINUTE), DATE_SUB(NOW(), INTERVAL 6934 MINUTE)),
('seed-imp-0031', 'seed-req-0031', 2, 2, 2, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 761 MINUTE), DATE_SUB(NOW(), INTERVAL 761 MINUTE)),
('seed-imp-0032', 'seed-req-0032', 2, 1, 2, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 581 MINUTE), DATE_SUB(NOW(), INTERVAL 581 MINUTE)),
('seed-imp-0033', 'seed-req-0033', 2, 3, 3, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 283 MINUTE), DATE_SUB(NOW(), INTERVAL 283 MINUTE)),
('seed-imp-0034', 'seed-req-0034', 2, 4, 4, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 8447 MINUTE), DATE_SUB(NOW(), INTERVAL 8447 MINUTE)),
('seed-imp-0035', 'seed-req-0035', 2, 2, 2, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 4969 MINUTE), DATE_SUB(NOW(), INTERVAL 4969 MINUTE)),
('seed-imp-0036', 'seed-req-0036', 2, 1, 2, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 8600 MINUTE), DATE_SUB(NOW(), INTERVAL 8600 MINUTE)),
('seed-imp-0037', 'seed-req-0037', 2, 3, 3, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 7664 MINUTE), DATE_SUB(NOW(), INTERVAL 7664 MINUTE)),
('seed-imp-0038', 'seed-req-0038', 2, 4, 4, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 1515 MINUTE), DATE_SUB(NOW(), INTERVAL 1515 MINUTE)),
('seed-imp-0039', 'seed-req-0039', 2, 2, 2, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 8279 MINUTE), DATE_SUB(NOW(), INTERVAL 8279 MINUTE)),
('seed-imp-0040', 'seed-req-0040', 2, 1, 2, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 423 MINUTE), DATE_SUB(NOW(), INTERVAL 423 MINUTE));
INSERT INTO ad_impression (event_id, request_id, campaign_id, slot_id, member_id, user_key, event_time, created_at) VALUES
('seed-imp-0041', 'seed-req-0041', 2, 3, 3, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 71 MINUTE), DATE_SUB(NOW(), INTERVAL 71 MINUTE)),
('seed-imp-0042', 'seed-req-0042', 2, 4, 4, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 7605 MINUTE), DATE_SUB(NOW(), INTERVAL 7605 MINUTE)),
('seed-imp-0043', 'seed-req-0043', 3, 4, 4, 'u_demo_chen', DATE_SUB(NOW(), INTERVAL 2383 MINUTE), DATE_SUB(NOW(), INTERVAL 2383 MINUTE)),
('seed-imp-0044', 'seed-req-0044', 3, 2, 2, 'u_demo_chen', DATE_SUB(NOW(), INTERVAL 6202 MINUTE), DATE_SUB(NOW(), INTERVAL 6202 MINUTE)),
('seed-imp-0045', 'seed-req-0045', 3, 1, 2, 'u_demo_chen', DATE_SUB(NOW(), INTERVAL 7447 MINUTE), DATE_SUB(NOW(), INTERVAL 7447 MINUTE)),
('seed-imp-0046', 'seed-req-0046', 3, 3, 3, 'u_demo_chen', DATE_SUB(NOW(), INTERVAL 1578 MINUTE), DATE_SUB(NOW(), INTERVAL 1578 MINUTE)),
('seed-imp-0047', 'seed-req-0047', 3, 4, 4, 'u_demo_chen', DATE_SUB(NOW(), INTERVAL 275 MINUTE), DATE_SUB(NOW(), INTERVAL 275 MINUTE)),
('seed-imp-0048', 'seed-req-0048', 3, 2, 2, 'u_demo_chen', DATE_SUB(NOW(), INTERVAL 1518 MINUTE), DATE_SUB(NOW(), INTERVAL 1518 MINUTE)),
('seed-imp-0049', 'seed-req-0049', 3, 1, 2, 'u_demo_chen', DATE_SUB(NOW(), INTERVAL 3095 MINUTE), DATE_SUB(NOW(), INTERVAL 3095 MINUTE)),
('seed-imp-0050', 'seed-req-0050', 3, 3, 3, 'u_demo_chen', DATE_SUB(NOW(), INTERVAL 3429 MINUTE), DATE_SUB(NOW(), INTERVAL 3429 MINUTE)),
('seed-imp-0051', 'seed-req-0051', 3, 4, 4, 'u_demo_chen', DATE_SUB(NOW(), INTERVAL 181 MINUTE), DATE_SUB(NOW(), INTERVAL 181 MINUTE)),
('seed-imp-0052', 'seed-req-0052', 3, 2, 2, 'u_demo_chen', DATE_SUB(NOW(), INTERVAL 5276 MINUTE), DATE_SUB(NOW(), INTERVAL 5276 MINUTE)),
('seed-imp-0053', 'seed-req-0053', 3, 1, 2, 'u_demo_chen', DATE_SUB(NOW(), INTERVAL 4539 MINUTE), DATE_SUB(NOW(), INTERVAL 4539 MINUTE)),
('seed-imp-0054', 'seed-req-0054', 3, 3, 3, 'u_demo_chen', DATE_SUB(NOW(), INTERVAL 3406 MINUTE), DATE_SUB(NOW(), INTERVAL 3406 MINUTE)),
('seed-imp-0055', 'seed-req-0055', 3, 4, 4, 'u_demo_chen', DATE_SUB(NOW(), INTERVAL 3020 MINUTE), DATE_SUB(NOW(), INTERVAL 3020 MINUTE)),
('seed-imp-0056', 'seed-req-0056', 3, 2, 2, 'u_demo_chen', DATE_SUB(NOW(), INTERVAL 2247 MINUTE), DATE_SUB(NOW(), INTERVAL 2247 MINUTE)),
('seed-imp-0057', 'seed-req-0057', 3, 1, 2, 'u_demo_chen', DATE_SUB(NOW(), INTERVAL 3417 MINUTE), DATE_SUB(NOW(), INTERVAL 3417 MINUTE)),
('seed-imp-0058', 'seed-req-0058', 3, 3, 3, 'u_demo_chen', DATE_SUB(NOW(), INTERVAL 5532 MINUTE), DATE_SUB(NOW(), INTERVAL 5532 MINUTE)),
('seed-imp-0059', 'seed-req-0059', 4, 2, 2, 'u_demo_chen', DATE_SUB(NOW(), INTERVAL 4115 MINUTE), DATE_SUB(NOW(), INTERVAL 4115 MINUTE)),
('seed-imp-0060', 'seed-req-0060', 4, 1, 2, 'u_demo_chen', DATE_SUB(NOW(), INTERVAL 5597 MINUTE), DATE_SUB(NOW(), INTERVAL 5597 MINUTE));
INSERT INTO ad_impression (event_id, request_id, campaign_id, slot_id, member_id, user_key, event_time, created_at) VALUES
('seed-imp-0061', 'seed-req-0061', 4, 3, 3, 'u_demo_chen', DATE_SUB(NOW(), INTERVAL 4538 MINUTE), DATE_SUB(NOW(), INTERVAL 4538 MINUTE)),
('seed-imp-0062', 'seed-req-0062', 4, 4, 4, 'u_demo_chen', DATE_SUB(NOW(), INTERVAL 7783 MINUTE), DATE_SUB(NOW(), INTERVAL 7783 MINUTE)),
('seed-imp-0063', 'seed-req-0063', 4, 2, 2, 'u_demo_chen', DATE_SUB(NOW(), INTERVAL 7557 MINUTE), DATE_SUB(NOW(), INTERVAL 7557 MINUTE)),
('seed-imp-0064', 'seed-req-0064', 4, 1, 2, 'u_demo_chen', DATE_SUB(NOW(), INTERVAL 4044 MINUTE), DATE_SUB(NOW(), INTERVAL 4044 MINUTE)),
('seed-imp-0065', 'seed-req-0065', 4, 3, 3, 'u_demo_chen', DATE_SUB(NOW(), INTERVAL 4552 MINUTE), DATE_SUB(NOW(), INTERVAL 4552 MINUTE)),
('seed-imp-0066', 'seed-req-0066', 4, 4, 4, 'u_demo_chen', DATE_SUB(NOW(), INTERVAL 4384 MINUTE), DATE_SUB(NOW(), INTERVAL 4384 MINUTE)),
('seed-imp-0067', 'seed-req-0067', 4, 2, 2, 'u_demo_chen', DATE_SUB(NOW(), INTERVAL 1255 MINUTE), DATE_SUB(NOW(), INTERVAL 1255 MINUTE)),
('seed-imp-0068', 'seed-req-0068', 4, 1, 2, 'u_demo_chen', DATE_SUB(NOW(), INTERVAL 7251 MINUTE), DATE_SUB(NOW(), INTERVAL 7251 MINUTE)),
('seed-imp-0069', 'seed-req-0069', 4, 3, 3, 'u_demo_chen', DATE_SUB(NOW(), INTERVAL 5206 MINUTE), DATE_SUB(NOW(), INTERVAL 5206 MINUTE)),
('seed-imp-0070', 'seed-req-0070', 4, 4, 4, 'u_demo_chen', DATE_SUB(NOW(), INTERVAL 4031 MINUTE), DATE_SUB(NOW(), INTERVAL 4031 MINUTE)),
('seed-imp-0071', 'seed-req-0071', 5, 1, 2, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 2116 MINUTE), DATE_SUB(NOW(), INTERVAL 2116 MINUTE)),
('seed-imp-0072', 'seed-req-0072', 5, 3, 3, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 1306 MINUTE), DATE_SUB(NOW(), INTERVAL 1306 MINUTE)),
('seed-imp-0073', 'seed-req-0073', 5, 4, 4, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 5230 MINUTE), DATE_SUB(NOW(), INTERVAL 5230 MINUTE)),
('seed-imp-0074', 'seed-req-0074', 5, 2, 2, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 7090 MINUTE), DATE_SUB(NOW(), INTERVAL 7090 MINUTE)),
('seed-imp-0075', 'seed-req-0075', 5, 1, 2, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 1002 MINUTE), DATE_SUB(NOW(), INTERVAL 1002 MINUTE)),
('seed-imp-0076', 'seed-req-0076', 5, 3, 3, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 2547 MINUTE), DATE_SUB(NOW(), INTERVAL 2547 MINUTE)),
('seed-imp-0077', 'seed-req-0077', 5, 4, 4, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 7457 MINUTE), DATE_SUB(NOW(), INTERVAL 7457 MINUTE)),
('seed-imp-0078', 'seed-req-0078', 5, 2, 2, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 4053 MINUTE), DATE_SUB(NOW(), INTERVAL 4053 MINUTE)),
('seed-imp-0079', 'seed-req-0079', 5, 1, 2, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 3277 MINUTE), DATE_SUB(NOW(), INTERVAL 3277 MINUTE)),
('seed-imp-0080', 'seed-req-0080', 5, 3, 3, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 8238 MINUTE), DATE_SUB(NOW(), INTERVAL 8238 MINUTE));
INSERT INTO ad_click (event_id, request_id, campaign_id, slot_id, member_id, user_key, event_time, created_at) VALUES
('seed-clk-0001', 'seed-req-0004', 1, 2, 2, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 7867 MINUTE), DATE_SUB(NOW(), INTERVAL 7867 MINUTE)),
('seed-clk-0002', 'seed-req-0010', 1, 3, 3, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 1573 MINUTE), DATE_SUB(NOW(), INTERVAL 1573 MINUTE)),
('seed-clk-0003', 'seed-req-0016', 1, 2, 2, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 7846 MINUTE), DATE_SUB(NOW(), INTERVAL 7846 MINUTE)),
('seed-clk-0004', 'seed-req-0022', 1, 3, 3, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 231 MINUTE), DATE_SUB(NOW(), INTERVAL 231 MINUTE)),
('seed-clk-0005', 'seed-req-0026', 2, 4, 4, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 8422 MINUTE), DATE_SUB(NOW(), INTERVAL 8422 MINUTE)),
('seed-clk-0006', 'seed-req-0030', 2, 4, 4, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 6934 MINUTE), DATE_SUB(NOW(), INTERVAL 6934 MINUTE)),
('seed-clk-0007', 'seed-req-0034', 2, 4, 4, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 8447 MINUTE), DATE_SUB(NOW(), INTERVAL 8447 MINUTE)),
('seed-clk-0008', 'seed-req-0037', 2, 3, 3, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 7664 MINUTE), DATE_SUB(NOW(), INTERVAL 7664 MINUTE)),
('seed-clk-0009', 'seed-req-0041', 2, 3, 3, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 71 MINUTE), DATE_SUB(NOW(), INTERVAL 71 MINUTE)),
('seed-clk-0010', 'seed-req-0045', 3, 1, 2, 'u_demo_chen', DATE_SUB(NOW(), INTERVAL 7447 MINUTE), DATE_SUB(NOW(), INTERVAL 7447 MINUTE)),
('seed-clk-0011', 'seed-req-0051', 3, 4, 4, 'u_demo_chen', DATE_SUB(NOW(), INTERVAL 181 MINUTE), DATE_SUB(NOW(), INTERVAL 181 MINUTE)),
('seed-clk-0012', 'seed-req-0056', 3, 2, 2, 'u_demo_chen', DATE_SUB(NOW(), INTERVAL 2247 MINUTE), DATE_SUB(NOW(), INTERVAL 2247 MINUTE)),
('seed-clk-0013', 'seed-req-0060', 4, 1, 2, 'u_demo_chen', DATE_SUB(NOW(), INTERVAL 5597 MINUTE), DATE_SUB(NOW(), INTERVAL 5597 MINUTE)),
('seed-clk-0014', 'seed-req-0063', 4, 2, 2, 'u_demo_chen', DATE_SUB(NOW(), INTERVAL 7557 MINUTE), DATE_SUB(NOW(), INTERVAL 7557 MINUTE)),
('seed-clk-0015', 'seed-req-0066', 4, 4, 4, 'u_demo_chen', DATE_SUB(NOW(), INTERVAL 4384 MINUTE), DATE_SUB(NOW(), INTERVAL 4384 MINUTE)),
('seed-clk-0016', 'seed-req-0069', 4, 3, 3, 'u_demo_chen', DATE_SUB(NOW(), INTERVAL 5206 MINUTE), DATE_SUB(NOW(), INTERVAL 5206 MINUTE)),
('seed-clk-0017', 'seed-req-0072', 5, 3, 3, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 1306 MINUTE), DATE_SUB(NOW(), INTERVAL 1306 MINUTE)),
('seed-clk-0018', 'seed-req-0076', 5, 3, 3, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 2547 MINUTE), DATE_SUB(NOW(), INTERVAL 2547 MINUTE)),
('seed-clk-0019', 'seed-req-0079', 5, 1, 2, 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 3277 MINUTE), DATE_SUB(NOW(), INTERVAL 3277 MINUTE));
INSERT INTO billing_record (event_type, event_id, campaign_id, member_id, slot_id, cost, media_income, platform_fee, settlement_id, event_time, created_at) VALUES
('IMPRESSION', 'seed-imp-0001', 1, 2, 1, 0.0600, 0.0480, 0.0120, NULL, DATE_SUB(NOW(), INTERVAL 8137 MINUTE), DATE_SUB(NOW(), INTERVAL 8137 MINUTE)),
('IMPRESSION', 'seed-imp-0002', 1, 3, 3, 0.0600, 0.0480, 0.0120, NULL, DATE_SUB(NOW(), INTERVAL 3153 MINUTE), DATE_SUB(NOW(), INTERVAL 3153 MINUTE)),
('IMPRESSION', 'seed-imp-0003', 1, 4, 4, 0.0600, 0.0480, 0.0120, NULL, DATE_SUB(NOW(), INTERVAL 8523 MINUTE), DATE_SUB(NOW(), INTERVAL 8523 MINUTE)),
('IMPRESSION', 'seed-imp-0004', 1, 2, 2, 0.0600, 0.0480, 0.0120, NULL, DATE_SUB(NOW(), INTERVAL 7867 MINUTE), DATE_SUB(NOW(), INTERVAL 7867 MINUTE)),
('CLICK', 'seed-clk-0001', 1, 2, 2, 0.0000, 0.0000, 0.0000, NULL, DATE_SUB(NOW(), INTERVAL 7867 MINUTE), DATE_SUB(NOW(), INTERVAL 7867 MINUTE)),
('IMPRESSION', 'seed-imp-0005', 1, 2, 1, 0.0600, 0.0480, 0.0120, NULL, DATE_SUB(NOW(), INTERVAL 2536 MINUTE), DATE_SUB(NOW(), INTERVAL 2536 MINUTE)),
('IMPRESSION', 'seed-imp-0006', 1, 3, 3, 0.0600, 0.0480, 0.0120, NULL, DATE_SUB(NOW(), INTERVAL 6340 MINUTE), DATE_SUB(NOW(), INTERVAL 6340 MINUTE)),
('IMPRESSION', 'seed-imp-0007', 1, 4, 4, 0.0600, 0.0480, 0.0120, NULL, DATE_SUB(NOW(), INTERVAL 2745 MINUTE), DATE_SUB(NOW(), INTERVAL 2745 MINUTE)),
('IMPRESSION', 'seed-imp-0008', 1, 2, 2, 0.0600, 0.0480, 0.0120, NULL, DATE_SUB(NOW(), INTERVAL 2716 MINUTE), DATE_SUB(NOW(), INTERVAL 2716 MINUTE)),
('IMPRESSION', 'seed-imp-0009', 1, 2, 1, 0.0600, 0.0480, 0.0120, NULL, DATE_SUB(NOW(), INTERVAL 7912 MINUTE), DATE_SUB(NOW(), INTERVAL 7912 MINUTE)),
('IMPRESSION', 'seed-imp-0010', 1, 3, 3, 0.0600, 0.0480, 0.0120, NULL, DATE_SUB(NOW(), INTERVAL 1573 MINUTE), DATE_SUB(NOW(), INTERVAL 1573 MINUTE)),
('CLICK', 'seed-clk-0002', 1, 3, 3, 0.0000, 0.0000, 0.0000, NULL, DATE_SUB(NOW(), INTERVAL 1573 MINUTE), DATE_SUB(NOW(), INTERVAL 1573 MINUTE)),
('IMPRESSION', 'seed-imp-0011', 1, 4, 4, 0.0600, 0.0480, 0.0120, NULL, DATE_SUB(NOW(), INTERVAL 791 MINUTE), DATE_SUB(NOW(), INTERVAL 791 MINUTE)),
('IMPRESSION', 'seed-imp-0012', 1, 2, 2, 0.0600, 0.0480, 0.0120, NULL, DATE_SUB(NOW(), INTERVAL 1668 MINUTE), DATE_SUB(NOW(), INTERVAL 1668 MINUTE)),
('IMPRESSION', 'seed-imp-0013', 1, 2, 1, 0.0600, 0.0480, 0.0120, NULL, DATE_SUB(NOW(), INTERVAL 2918 MINUTE), DATE_SUB(NOW(), INTERVAL 2918 MINUTE)),
('IMPRESSION', 'seed-imp-0014', 1, 3, 3, 0.0600, 0.0480, 0.0120, NULL, DATE_SUB(NOW(), INTERVAL 1973 MINUTE), DATE_SUB(NOW(), INTERVAL 1973 MINUTE)),
('IMPRESSION', 'seed-imp-0015', 1, 4, 4, 0.0600, 0.0480, 0.0120, NULL, DATE_SUB(NOW(), INTERVAL 2611 MINUTE), DATE_SUB(NOW(), INTERVAL 2611 MINUTE)),
('IMPRESSION', 'seed-imp-0016', 1, 2, 2, 0.0600, 0.0480, 0.0120, NULL, DATE_SUB(NOW(), INTERVAL 7846 MINUTE), DATE_SUB(NOW(), INTERVAL 7846 MINUTE)),
('CLICK', 'seed-clk-0003', 1, 2, 2, 0.0000, 0.0000, 0.0000, NULL, DATE_SUB(NOW(), INTERVAL 7846 MINUTE), DATE_SUB(NOW(), INTERVAL 7846 MINUTE)),
('IMPRESSION', 'seed-imp-0017', 1, 2, 1, 0.0600, 0.0480, 0.0120, NULL, DATE_SUB(NOW(), INTERVAL 5262 MINUTE), DATE_SUB(NOW(), INTERVAL 5262 MINUTE));
INSERT INTO billing_record (event_type, event_id, campaign_id, member_id, slot_id, cost, media_income, platform_fee, settlement_id, event_time, created_at) VALUES
('IMPRESSION', 'seed-imp-0018', 1, 3, 3, 0.0600, 0.0480, 0.0120, NULL, DATE_SUB(NOW(), INTERVAL 4434 MINUTE), DATE_SUB(NOW(), INTERVAL 4434 MINUTE)),
('IMPRESSION', 'seed-imp-0019', 1, 4, 4, 0.0600, 0.0480, 0.0120, NULL, DATE_SUB(NOW(), INTERVAL 1770 MINUTE), DATE_SUB(NOW(), INTERVAL 1770 MINUTE)),
('IMPRESSION', 'seed-imp-0020', 1, 2, 2, 0.0600, 0.0480, 0.0120, NULL, DATE_SUB(NOW(), INTERVAL 534 MINUTE), DATE_SUB(NOW(), INTERVAL 534 MINUTE)),
('IMPRESSION', 'seed-imp-0021', 1, 2, 1, 0.0600, 0.0480, 0.0120, NULL, DATE_SUB(NOW(), INTERVAL 109 MINUTE), DATE_SUB(NOW(), INTERVAL 109 MINUTE)),
('IMPRESSION', 'seed-imp-0022', 1, 3, 3, 0.0600, 0.0480, 0.0120, NULL, DATE_SUB(NOW(), INTERVAL 231 MINUTE), DATE_SUB(NOW(), INTERVAL 231 MINUTE)),
('CLICK', 'seed-clk-0004', 1, 3, 3, 0.0000, 0.0000, 0.0000, NULL, DATE_SUB(NOW(), INTERVAL 231 MINUTE), DATE_SUB(NOW(), INTERVAL 231 MINUTE)),
('IMPRESSION', 'seed-imp-0023', 1, 4, 4, 0.0600, 0.0480, 0.0120, NULL, DATE_SUB(NOW(), INTERVAL 8293 MINUTE), DATE_SUB(NOW(), INTERVAL 8293 MINUTE)),
('IMPRESSION', 'seed-imp-0024', 1, 2, 2, 0.0600, 0.0480, 0.0120, NULL, DATE_SUB(NOW(), INTERVAL 2007 MINUTE), DATE_SUB(NOW(), INTERVAL 2007 MINUTE)),
('IMPRESSION', 'seed-imp-0025', 2, 3, 3, 0.0000, 0.0000, 0.0000, NULL, DATE_SUB(NOW(), INTERVAL 1363 MINUTE), DATE_SUB(NOW(), INTERVAL 1363 MINUTE)),
('IMPRESSION', 'seed-imp-0026', 2, 4, 4, 0.0000, 0.0000, 0.0000, NULL, DATE_SUB(NOW(), INTERVAL 8422 MINUTE), DATE_SUB(NOW(), INTERVAL 8422 MINUTE)),
('CLICK', 'seed-clk-0005', 2, 4, 4, 1.5000, 1.2000, 0.3000, NULL, DATE_SUB(NOW(), INTERVAL 8422 MINUTE), DATE_SUB(NOW(), INTERVAL 8422 MINUTE)),
('IMPRESSION', 'seed-imp-0027', 2, 2, 2, 0.0000, 0.0000, 0.0000, NULL, DATE_SUB(NOW(), INTERVAL 7012 MINUTE), DATE_SUB(NOW(), INTERVAL 7012 MINUTE)),
('IMPRESSION', 'seed-imp-0028', 2, 2, 1, 0.0000, 0.0000, 0.0000, NULL, DATE_SUB(NOW(), INTERVAL 3781 MINUTE), DATE_SUB(NOW(), INTERVAL 3781 MINUTE)),
('IMPRESSION', 'seed-imp-0029', 2, 3, 3, 0.0000, 0.0000, 0.0000, NULL, DATE_SUB(NOW(), INTERVAL 3330 MINUTE), DATE_SUB(NOW(), INTERVAL 3330 MINUTE)),
('IMPRESSION', 'seed-imp-0030', 2, 4, 4, 0.0000, 0.0000, 0.0000, NULL, DATE_SUB(NOW(), INTERVAL 6934 MINUTE), DATE_SUB(NOW(), INTERVAL 6934 MINUTE)),
('CLICK', 'seed-clk-0006', 2, 4, 4, 1.5000, 1.2000, 0.3000, NULL, DATE_SUB(NOW(), INTERVAL 6934 MINUTE), DATE_SUB(NOW(), INTERVAL 6934 MINUTE)),
('IMPRESSION', 'seed-imp-0031', 2, 2, 2, 0.0000, 0.0000, 0.0000, NULL, DATE_SUB(NOW(), INTERVAL 761 MINUTE), DATE_SUB(NOW(), INTERVAL 761 MINUTE)),
('IMPRESSION', 'seed-imp-0032', 2, 2, 1, 0.0000, 0.0000, 0.0000, NULL, DATE_SUB(NOW(), INTERVAL 581 MINUTE), DATE_SUB(NOW(), INTERVAL 581 MINUTE)),
('IMPRESSION', 'seed-imp-0033', 2, 3, 3, 0.0000, 0.0000, 0.0000, NULL, DATE_SUB(NOW(), INTERVAL 283 MINUTE), DATE_SUB(NOW(), INTERVAL 283 MINUTE)),
('IMPRESSION', 'seed-imp-0034', 2, 4, 4, 0.0000, 0.0000, 0.0000, NULL, DATE_SUB(NOW(), INTERVAL 8447 MINUTE), DATE_SUB(NOW(), INTERVAL 8447 MINUTE));
INSERT INTO billing_record (event_type, event_id, campaign_id, member_id, slot_id, cost, media_income, platform_fee, settlement_id, event_time, created_at) VALUES
('CLICK', 'seed-clk-0007', 2, 4, 4, 1.5000, 1.2000, 0.3000, NULL, DATE_SUB(NOW(), INTERVAL 8447 MINUTE), DATE_SUB(NOW(), INTERVAL 8447 MINUTE)),
('IMPRESSION', 'seed-imp-0035', 2, 2, 2, 0.0000, 0.0000, 0.0000, NULL, DATE_SUB(NOW(), INTERVAL 4969 MINUTE), DATE_SUB(NOW(), INTERVAL 4969 MINUTE)),
('IMPRESSION', 'seed-imp-0036', 2, 2, 1, 0.0000, 0.0000, 0.0000, NULL, DATE_SUB(NOW(), INTERVAL 8600 MINUTE), DATE_SUB(NOW(), INTERVAL 8600 MINUTE)),
('IMPRESSION', 'seed-imp-0037', 2, 3, 3, 0.0000, 0.0000, 0.0000, NULL, DATE_SUB(NOW(), INTERVAL 7664 MINUTE), DATE_SUB(NOW(), INTERVAL 7664 MINUTE)),
('CLICK', 'seed-clk-0008', 2, 3, 3, 1.5000, 1.2000, 0.3000, NULL, DATE_SUB(NOW(), INTERVAL 7664 MINUTE), DATE_SUB(NOW(), INTERVAL 7664 MINUTE)),
('IMPRESSION', 'seed-imp-0038', 2, 4, 4, 0.0000, 0.0000, 0.0000, NULL, DATE_SUB(NOW(), INTERVAL 1515 MINUTE), DATE_SUB(NOW(), INTERVAL 1515 MINUTE)),
('IMPRESSION', 'seed-imp-0039', 2, 2, 2, 0.0000, 0.0000, 0.0000, NULL, DATE_SUB(NOW(), INTERVAL 8279 MINUTE), DATE_SUB(NOW(), INTERVAL 8279 MINUTE)),
('IMPRESSION', 'seed-imp-0040', 2, 2, 1, 0.0000, 0.0000, 0.0000, NULL, DATE_SUB(NOW(), INTERVAL 423 MINUTE), DATE_SUB(NOW(), INTERVAL 423 MINUTE)),
('IMPRESSION', 'seed-imp-0041', 2, 3, 3, 0.0000, 0.0000, 0.0000, NULL, DATE_SUB(NOW(), INTERVAL 71 MINUTE), DATE_SUB(NOW(), INTERVAL 71 MINUTE)),
('CLICK', 'seed-clk-0009', 2, 3, 3, 1.5000, 1.2000, 0.3000, NULL, DATE_SUB(NOW(), INTERVAL 71 MINUTE), DATE_SUB(NOW(), INTERVAL 71 MINUTE)),
('IMPRESSION', 'seed-imp-0042', 2, 4, 4, 0.0000, 0.0000, 0.0000, NULL, DATE_SUB(NOW(), INTERVAL 7605 MINUTE), DATE_SUB(NOW(), INTERVAL 7605 MINUTE)),
('IMPRESSION', 'seed-imp-0043', 3, 4, 4, 0.0700, 0.0560, 0.0140, NULL, DATE_SUB(NOW(), INTERVAL 2383 MINUTE), DATE_SUB(NOW(), INTERVAL 2383 MINUTE)),
('IMPRESSION', 'seed-imp-0044', 3, 2, 2, 0.0700, 0.0560, 0.0140, NULL, DATE_SUB(NOW(), INTERVAL 6202 MINUTE), DATE_SUB(NOW(), INTERVAL 6202 MINUTE)),
('IMPRESSION', 'seed-imp-0045', 3, 2, 1, 0.0700, 0.0560, 0.0140, NULL, DATE_SUB(NOW(), INTERVAL 7447 MINUTE), DATE_SUB(NOW(), INTERVAL 7447 MINUTE)),
('CLICK', 'seed-clk-0010', 3, 2, 1, 0.0000, 0.0000, 0.0000, NULL, DATE_SUB(NOW(), INTERVAL 7447 MINUTE), DATE_SUB(NOW(), INTERVAL 7447 MINUTE)),
('IMPRESSION', 'seed-imp-0046', 3, 3, 3, 0.0700, 0.0560, 0.0140, NULL, DATE_SUB(NOW(), INTERVAL 1578 MINUTE), DATE_SUB(NOW(), INTERVAL 1578 MINUTE)),
('IMPRESSION', 'seed-imp-0047', 3, 4, 4, 0.0700, 0.0560, 0.0140, NULL, DATE_SUB(NOW(), INTERVAL 275 MINUTE), DATE_SUB(NOW(), INTERVAL 275 MINUTE)),
('IMPRESSION', 'seed-imp-0048', 3, 2, 2, 0.0700, 0.0560, 0.0140, NULL, DATE_SUB(NOW(), INTERVAL 1518 MINUTE), DATE_SUB(NOW(), INTERVAL 1518 MINUTE)),
('IMPRESSION', 'seed-imp-0049', 3, 2, 1, 0.0700, 0.0560, 0.0140, NULL, DATE_SUB(NOW(), INTERVAL 3095 MINUTE), DATE_SUB(NOW(), INTERVAL 3095 MINUTE)),
('IMPRESSION', 'seed-imp-0050', 3, 3, 3, 0.0700, 0.0560, 0.0140, NULL, DATE_SUB(NOW(), INTERVAL 3429 MINUTE), DATE_SUB(NOW(), INTERVAL 3429 MINUTE));
INSERT INTO billing_record (event_type, event_id, campaign_id, member_id, slot_id, cost, media_income, platform_fee, settlement_id, event_time, created_at) VALUES
('IMPRESSION', 'seed-imp-0051', 3, 4, 4, 0.0700, 0.0560, 0.0140, NULL, DATE_SUB(NOW(), INTERVAL 181 MINUTE), DATE_SUB(NOW(), INTERVAL 181 MINUTE)),
('CLICK', 'seed-clk-0011', 3, 4, 4, 0.0000, 0.0000, 0.0000, NULL, DATE_SUB(NOW(), INTERVAL 181 MINUTE), DATE_SUB(NOW(), INTERVAL 181 MINUTE)),
('IMPRESSION', 'seed-imp-0052', 3, 2, 2, 0.0700, 0.0560, 0.0140, NULL, DATE_SUB(NOW(), INTERVAL 5276 MINUTE), DATE_SUB(NOW(), INTERVAL 5276 MINUTE)),
('IMPRESSION', 'seed-imp-0053', 3, 2, 1, 0.0700, 0.0560, 0.0140, NULL, DATE_SUB(NOW(), INTERVAL 4539 MINUTE), DATE_SUB(NOW(), INTERVAL 4539 MINUTE)),
('IMPRESSION', 'seed-imp-0054', 3, 3, 3, 0.0700, 0.0560, 0.0140, NULL, DATE_SUB(NOW(), INTERVAL 3406 MINUTE), DATE_SUB(NOW(), INTERVAL 3406 MINUTE)),
('IMPRESSION', 'seed-imp-0055', 3, 4, 4, 0.0700, 0.0560, 0.0140, NULL, DATE_SUB(NOW(), INTERVAL 3020 MINUTE), DATE_SUB(NOW(), INTERVAL 3020 MINUTE)),
('IMPRESSION', 'seed-imp-0056', 3, 2, 2, 0.0700, 0.0560, 0.0140, NULL, DATE_SUB(NOW(), INTERVAL 2247 MINUTE), DATE_SUB(NOW(), INTERVAL 2247 MINUTE)),
('CLICK', 'seed-clk-0012', 3, 2, 2, 0.0000, 0.0000, 0.0000, NULL, DATE_SUB(NOW(), INTERVAL 2247 MINUTE), DATE_SUB(NOW(), INTERVAL 2247 MINUTE)),
('IMPRESSION', 'seed-imp-0057', 3, 2, 1, 0.0700, 0.0560, 0.0140, NULL, DATE_SUB(NOW(), INTERVAL 3417 MINUTE), DATE_SUB(NOW(), INTERVAL 3417 MINUTE)),
('IMPRESSION', 'seed-imp-0058', 3, 3, 3, 0.0700, 0.0560, 0.0140, NULL, DATE_SUB(NOW(), INTERVAL 5532 MINUTE), DATE_SUB(NOW(), INTERVAL 5532 MINUTE)),
('IMPRESSION', 'seed-imp-0059', 4, 2, 2, 0.0000, 0.0000, 0.0000, NULL, DATE_SUB(NOW(), INTERVAL 4115 MINUTE), DATE_SUB(NOW(), INTERVAL 4115 MINUTE)),
('IMPRESSION', 'seed-imp-0060', 4, 2, 1, 0.0000, 0.0000, 0.0000, NULL, DATE_SUB(NOW(), INTERVAL 5597 MINUTE), DATE_SUB(NOW(), INTERVAL 5597 MINUTE)),
('CLICK', 'seed-clk-0013', 4, 2, 1, 1.2000, 0.9600, 0.2400, NULL, DATE_SUB(NOW(), INTERVAL 5597 MINUTE), DATE_SUB(NOW(), INTERVAL 5597 MINUTE)),
('IMPRESSION', 'seed-imp-0061', 4, 3, 3, 0.0000, 0.0000, 0.0000, NULL, DATE_SUB(NOW(), INTERVAL 4538 MINUTE), DATE_SUB(NOW(), INTERVAL 4538 MINUTE)),
('IMPRESSION', 'seed-imp-0062', 4, 4, 4, 0.0000, 0.0000, 0.0000, NULL, DATE_SUB(NOW(), INTERVAL 7783 MINUTE), DATE_SUB(NOW(), INTERVAL 7783 MINUTE)),
('IMPRESSION', 'seed-imp-0063', 4, 2, 2, 0.0000, 0.0000, 0.0000, NULL, DATE_SUB(NOW(), INTERVAL 7557 MINUTE), DATE_SUB(NOW(), INTERVAL 7557 MINUTE)),
('CLICK', 'seed-clk-0014', 4, 2, 2, 1.2000, 0.9600, 0.2400, NULL, DATE_SUB(NOW(), INTERVAL 7557 MINUTE), DATE_SUB(NOW(), INTERVAL 7557 MINUTE)),
('IMPRESSION', 'seed-imp-0064', 4, 2, 1, 0.0000, 0.0000, 0.0000, NULL, DATE_SUB(NOW(), INTERVAL 4044 MINUTE), DATE_SUB(NOW(), INTERVAL 4044 MINUTE)),
('IMPRESSION', 'seed-imp-0065', 4, 3, 3, 0.0000, 0.0000, 0.0000, NULL, DATE_SUB(NOW(), INTERVAL 4552 MINUTE), DATE_SUB(NOW(), INTERVAL 4552 MINUTE)),
('IMPRESSION', 'seed-imp-0066', 4, 4, 4, 0.0000, 0.0000, 0.0000, NULL, DATE_SUB(NOW(), INTERVAL 4384 MINUTE), DATE_SUB(NOW(), INTERVAL 4384 MINUTE));
INSERT INTO billing_record (event_type, event_id, campaign_id, member_id, slot_id, cost, media_income, platform_fee, settlement_id, event_time, created_at) VALUES
('CLICK', 'seed-clk-0015', 4, 4, 4, 1.2000, 0.9600, 0.2400, NULL, DATE_SUB(NOW(), INTERVAL 4384 MINUTE), DATE_SUB(NOW(), INTERVAL 4384 MINUTE)),
('IMPRESSION', 'seed-imp-0067', 4, 2, 2, 0.0000, 0.0000, 0.0000, NULL, DATE_SUB(NOW(), INTERVAL 1255 MINUTE), DATE_SUB(NOW(), INTERVAL 1255 MINUTE)),
('IMPRESSION', 'seed-imp-0068', 4, 2, 1, 0.0000, 0.0000, 0.0000, NULL, DATE_SUB(NOW(), INTERVAL 7251 MINUTE), DATE_SUB(NOW(), INTERVAL 7251 MINUTE)),
('IMPRESSION', 'seed-imp-0069', 4, 3, 3, 0.0000, 0.0000, 0.0000, NULL, DATE_SUB(NOW(), INTERVAL 5206 MINUTE), DATE_SUB(NOW(), INTERVAL 5206 MINUTE)),
('CLICK', 'seed-clk-0016', 4, 3, 3, 1.2000, 0.9600, 0.2400, NULL, DATE_SUB(NOW(), INTERVAL 5206 MINUTE), DATE_SUB(NOW(), INTERVAL 5206 MINUTE)),
('IMPRESSION', 'seed-imp-0070', 4, 4, 4, 0.0000, 0.0000, 0.0000, NULL, DATE_SUB(NOW(), INTERVAL 4031 MINUTE), DATE_SUB(NOW(), INTERVAL 4031 MINUTE)),
('IMPRESSION', 'seed-imp-0071', 5, 2, 1, 0.0000, 0.0000, 0.0000, NULL, DATE_SUB(NOW(), INTERVAL 2116 MINUTE), DATE_SUB(NOW(), INTERVAL 2116 MINUTE)),
('IMPRESSION', 'seed-imp-0072', 5, 3, 3, 0.0000, 0.0000, 0.0000, NULL, DATE_SUB(NOW(), INTERVAL 1306 MINUTE), DATE_SUB(NOW(), INTERVAL 1306 MINUTE)),
('CLICK', 'seed-clk-0017', 5, 3, 3, 1.6000, 1.2800, 0.3200, NULL, DATE_SUB(NOW(), INTERVAL 1306 MINUTE), DATE_SUB(NOW(), INTERVAL 1306 MINUTE)),
('IMPRESSION', 'seed-imp-0073', 5, 4, 4, 0.0000, 0.0000, 0.0000, NULL, DATE_SUB(NOW(), INTERVAL 5230 MINUTE), DATE_SUB(NOW(), INTERVAL 5230 MINUTE)),
('IMPRESSION', 'seed-imp-0074', 5, 2, 2, 0.0000, 0.0000, 0.0000, NULL, DATE_SUB(NOW(), INTERVAL 7090 MINUTE), DATE_SUB(NOW(), INTERVAL 7090 MINUTE)),
('IMPRESSION', 'seed-imp-0075', 5, 2, 1, 0.0000, 0.0000, 0.0000, NULL, DATE_SUB(NOW(), INTERVAL 1002 MINUTE), DATE_SUB(NOW(), INTERVAL 1002 MINUTE)),
('IMPRESSION', 'seed-imp-0076', 5, 3, 3, 0.0000, 0.0000, 0.0000, NULL, DATE_SUB(NOW(), INTERVAL 2547 MINUTE), DATE_SUB(NOW(), INTERVAL 2547 MINUTE)),
('CLICK', 'seed-clk-0018', 5, 3, 3, 1.6000, 1.2800, 0.3200, NULL, DATE_SUB(NOW(), INTERVAL 2547 MINUTE), DATE_SUB(NOW(), INTERVAL 2547 MINUTE)),
('IMPRESSION', 'seed-imp-0077', 5, 4, 4, 0.0000, 0.0000, 0.0000, NULL, DATE_SUB(NOW(), INTERVAL 7457 MINUTE), DATE_SUB(NOW(), INTERVAL 7457 MINUTE)),
('IMPRESSION', 'seed-imp-0078', 5, 2, 2, 0.0000, 0.0000, 0.0000, NULL, DATE_SUB(NOW(), INTERVAL 4053 MINUTE), DATE_SUB(NOW(), INTERVAL 4053 MINUTE)),
('IMPRESSION', 'seed-imp-0079', 5, 2, 1, 0.0000, 0.0000, 0.0000, NULL, DATE_SUB(NOW(), INTERVAL 3277 MINUTE), DATE_SUB(NOW(), INTERVAL 3277 MINUTE)),
('CLICK', 'seed-clk-0019', 5, 2, 1, 1.6000, 1.2800, 0.3200, NULL, DATE_SUB(NOW(), INTERVAL 3277 MINUTE), DATE_SUB(NOW(), INTERVAL 3277 MINUTE)),
('IMPRESSION', 'seed-imp-0080', 5, 3, 3, 0.0000, 0.0000, 0.0000, NULL, DATE_SUB(NOW(), INTERVAL 8238 MINUTE), DATE_SUB(NOW(), INTERVAL 8238 MINUTE));

-- 根据计费流水回填广告已消耗预算，保证演示数据自洽
UPDATE ad_campaign c SET budget_spent = COALESCE((SELECT SUM(b.cost) FROM billing_record b WHERE b.campaign_id = c.id), 0);

