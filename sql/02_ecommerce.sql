-- =====================================================================
-- 星选商城（电商网站）独立数据库：adcloud_ecommerce
-- 包含：用户、商家、分类、商品、本地浏览上报日志、广告提交镜像记录
-- =====================================================================
CREATE DATABASE IF NOT EXISTS adcloud_ecommerce
    DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE adcloud_ecommerce;

SET NAMES utf8mb4;

CREATE TABLE shopper (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    username VARCHAR(50) NOT NULL UNIQUE,
    password_hash VARCHAR(200) NOT NULL,
    display_name VARCHAR(80) NOT NULL,
    passport_key VARCHAR(64) NOT NULL UNIQUE COMMENT '跨站访客标识',
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE merchant (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    username VARCHAR(50) NOT NULL UNIQUE,
    password_hash VARCHAR(200) NOT NULL,
    shop_name VARCHAR(100) NOT NULL,
    contact_name VARCHAR(80) DEFAULT '',
    contact_email VARCHAR(120) DEFAULT '',
    tagline VARCHAR(200) DEFAULT '',
    description VARCHAR(500) DEFAULT '',
    brand_color VARCHAR(20) DEFAULT '#ee5b33',
    status VARCHAR(16) NOT NULL DEFAULT 'ACTIVE',
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE category (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(50) NOT NULL UNIQUE,
    sort_order INT NOT NULL DEFAULT 0
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE product (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    merchant_id BIGINT NOT NULL,
    category_id BIGINT NOT NULL,
    name VARCHAR(120) NOT NULL,
    subtitle VARCHAR(200) DEFAULT '',
    description TEXT,
    price DECIMAL(10,2) NOT NULL,
    image_file VARCHAR(100) NOT NULL,
    stock INT NOT NULL DEFAULT 0,
    sales INT NOT NULL DEFAULT 0,
    status VARCHAR(16) NOT NULL DEFAULT 'ACTIVE' COMMENT 'ACTIVE / OFFLINE',
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_product_merchant (merchant_id),
    INDEX idx_product_category (category_id),
    INDEX idx_product_status (status),
    CONSTRAINT fk_product_merchant FOREIGN KEY (merchant_id) REFERENCES merchant(id),
    CONSTRAINT fk_product_category FOREIGN KEY (category_id) REFERENCES category(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 电商站自己的浏览日志与上报结果（不是平台的行为/兴趣表）
CREATE TABLE behavior_log (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    event_id VARCHAR(80) NOT NULL UNIQUE,
    user_key VARCHAR(64) NOT NULL,
    shopper_id BIGINT NULL,
    product_id BIGINT NOT NULL,
    product_name VARCHAR(200) NOT NULL,
    category_name VARCHAR(80) NOT NULL,
    event_type VARCHAR(20) NOT NULL,
    report_status VARCHAR(16) NOT NULL DEFAULT 'SUCCESS' COMMENT 'SUCCESS / FAILED',
    response_message VARCHAR(255) DEFAULT '',
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_log_user (user_key, created_at),
    CONSTRAINT fk_log_shopper FOREIGN KEY (shopper_id) REFERENCES shopper(id),
    CONSTRAINT fk_log_product FOREIGN KEY (product_id) REFERENCES product(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 商家在电商站提交广告后保存的本地记录；状态通过平台开放接口刷新
CREATE TABLE ad_submission (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    merchant_id BIGINT NOT NULL,
    product_id BIGINT NOT NULL,
    platform_campaign_id BIGINT NULL UNIQUE COMMENT '广告平台返回的广告 ID',
    campaign_name VARCHAR(120) NOT NULL,
    creative_title VARCHAR(120) NOT NULL,
    creative_subtitle VARCHAR(255) DEFAULT '',
    budget_total DECIMAL(12,4) NOT NULL,
    billing_model VARCHAR(8) NOT NULL,
    bid_amount DECIMAL(10,4) NOT NULL,
    status VARCHAR(16) NOT NULL DEFAULT 'PENDING',
    audit_remark VARCHAR(255) NULL,
    platform_message VARCHAR(255) DEFAULT '',
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_submission_merchant (merchant_id),
    CONSTRAINT fk_submission_merchant FOREIGN KEY (merchant_id) REFERENCES merchant(id),
    CONSTRAINT fk_submission_product FOREIGN KEY (product_id) REFERENCES product(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- =====================================================================
-- 初始化数据
-- =====================================================================
INSERT INTO shopper (id, username, password_hash, display_name, passport_key, created_at) VALUES
(1, 'lin', 'pbkdf2$120000$8dbaf7121cd0aca967fdee684fee3ea1$cea50e8ac4da81b75b296ad201d2c978d116261e0407f845f17452654ea5c336', '林小满', 'u_demo_lin', DATE_SUB(NOW(), INTERVAL 30 DAY)),
(2, 'chen', 'pbkdf2$120000$76dc20a12f711d96236b672289906f6f$f20548052a3fd28756a7e8b86529cc73ba690fab5fe64f96a4ef13f2d6965325', '陈一鸣', 'u_demo_chen', DATE_SUB(NOW(), INTERVAL 30 DAY));

INSERT INTO merchant (id, username, password_hash, shop_name, contact_name, contact_email, tagline, description, brand_color, status, created_at) VALUES
(1, 'xingye', 'pbkdf2$120000$2b664550ac4e44486b761c9fc01ca24c$13afb5991191ddfc8e2ccb33cf8c63af90f63f2d47d0d2a7df174839b70ee894', '星野数码旗舰店', '周星野', 'xingye@starmall.demo', '影像、性能与设计，都要刚刚好', '专注消费电子与智能硬件，从影像旗舰到轻薄本，让科技自然地进入日常生活。', '#ee5b33', 'ACTIVE', DATE_SUB(NOW(), INTERVAL 40 DAY)),
(2, 'shancha', 'pbkdf2$120000$45b1ddd53d2325f8237a39097710f2b3$a85e95b3c20b45a7e978dd91d06df71b6c2ea173d418157e53f86c79da9d8089', '山茶集美妆旗舰店', '苏山茶', 'shancha@starmall.demo', '温和有效，陪肌肤度过每一个换季', '以山茶花精粹为核心，做敏感肌也能安心使用的日常修护与底妆产品。', '#c86a67', 'ACTIVE', DATE_SUB(NOW(), INTERVAL 38 DAY)),
(3, 'chenxing', 'pbkdf2$120000$e9e07a124963e6a2125b0dadddad82b9$d93044d12579af28bd622df839814178a8db0261b4d4732525679fc6ba0d6d9c', '晨醒咖啡官方店', '许晨', 'chenxing@starmall.demo', '把清晨的第一缕香气，装进口袋', '从冷萃咖啡液到挂耳礼盒，为忙碌的日常提供一杯简单、稳定、好喝的手边咖啡。', '#a87343', 'ACTIVE', DATE_SUB(NOW(), INTERVAL 35 DAY)),
(4, 'zhufeng', 'pbkdf2$120000$6e023fe936af4340c2d525772514b1bc$5118441ffd877add7718076f5b19f837514162fa885090283e4307539264635c', '逐风运动旗舰店', '陆逐风', 'zhufeng@starmall.demo', '轻一点，再轻一点，去追风', '面向城市跑者的轻量运动装备，用更轻的鞋身和更稳的回弹陪你跑得更远。', '#2a6f76', 'ACTIVE', DATE_SUB(NOW(), INTERVAL 32 DAY));

INSERT INTO category (id, name, sort_order) VALUES
(1, '数码', 1), (2, '美妆', 2), (3, '食品', 3), (4, '运动', 4);

INSERT INTO product (id, merchant_id, category_id, name, subtitle, description, price, image_file, stock, sales, status, created_at) VALUES
(1, 1, 1, '星野 X1 旗舰手机', '2 亿像素影像旗舰', '星野 X1 搭载 2 亿像素主摄与全新夜景算法，夜色也能拍得通透。5500mAh 大电池搭配 80W 闪充，从早到晚都从容。', 4299.00, 'phone.svg', 128, 2864, 'ACTIVE', DATE_SUB(NOW(), INTERVAL 35 DAY)),
(2, 1, 1, '星野 Air 轻薄笔记本', '1.09kg 全金属机身', '2.8K 高刷屏、1.09kg 轻薄机身，兼顾通勤携带与桌面效率。长续航设计，让灵感不再被插座限制。', 5699.00, 'laptop.svg', 76, 932, 'ACTIVE', DATE_SUB(NOW(), INTERVAL 34 DAY)),
(3, 1, 1, '云感 Pro 降噪耳机', '48dB 深度降噪', '双馈主动降噪与自适应通透模式，通勤、学习、专注都更安静。柔软记忆棉耳罩，久戴依然舒适。', 899.00, 'headphones.svg', 240, 4310, 'ACTIVE', DATE_SUB(NOW(), INTERVAL 33 DAY)),
(4, 1, 1, '星野 Watch S 智能手表', '运动健康长续航', '双频 GPS、心率与血氧监测，14 天典型续航。轻量表身与多场景运动模式，陪你认真对待每一次运动。', 1299.00, 'watch.svg', 156, 1208, 'ACTIVE', DATE_SUB(NOW(), INTERVAL 32 DAY)),
(5, 2, 2, '山茶精华修护液', '换季修护 · 7 天稳住屏障', '高浓度山茶花精粹搭配神经酰胺，舒缓泛红、强韧屏障。轻盈水感质地，四季都适用。', 329.00, 'skincare.svg', 310, 6801, 'ACTIVE', DATE_SUB(NOW(), INTERVAL 30 DAY)),
(6, 2, 2, '山茶奶油肌气垫', '轻拍融肤 · 12 小时持妆', '细腻粉体与山茶精粹结合，打造自然柔焦的奶油肌妆效，反复叠加也不厚重。', 219.00, 'cushion.svg', 280, 3522, 'ACTIVE', DATE_SUB(NOW(), INTERVAL 29 DAY)),
(7, 2, 2, '山茶花面霜', '润而不腻的夜间修护', '绵密乳霜质地，夜间厚敷一觉醒来肌肤更柔软。帮助缓解干燥紧绷，提升肌肤自身锁水力。', 289.00, 'cream.svg', 198, 2960, 'ACTIVE', DATE_SUB(NOW(), INTERVAL 28 DAY)),
(8, 3, 3, '晨醒冷萃咖啡液', '3 秒一杯冰鲜冷萃', '12 小时低温慢萃，0 糖 0 脂，冷热水即溶。独立小包装，办公室和旅行都可以随手来一杯。', 69.00, 'coffee.svg', 998, 9114, 'ACTIVE', DATE_SUB(NOW(), INTERVAL 26 DAY)),
(9, 3, 3, '晨醒挂耳咖啡礼盒', '五种产地风味', '从坚果调、花果调到可可调，一盒喝遍不同产地。氮气锁鲜包装，把咖啡馆装进口袋。', 128.00, 'coffee-gift.svg', 720, 4103, 'ACTIVE', DATE_SUB(NOW(), INTERVAL 25 DAY)),
(10, 4, 4, '逐风轻跃跑鞋', '单只 198g · 轻盈回弹', '一体织鞋面贴合脚型，超临界中底带来轻量回弹。适合日常City Run与轻量训练，让每一步都更轻松。', 499.00, 'shoes.svg', 420, 5288, 'ACTIVE', DATE_SUB(NOW(), INTERVAL 24 DAY));

-- 本地浏览日志初始化，与广告平台预置行为保持对应，便于演示“我的足迹”
INSERT INTO behavior_log (event_id, user_key, shopper_id, product_id, product_name, category_name, event_type, report_status, response_message, created_at) VALUES
('seed-evt-lin-001', 'u_demo_lin', 1, 1, '星野 X1 旗舰手机', '数码', 'VIEW', 'SUCCESS', '初始化演示数据', DATE_SUB(NOW(), INTERVAL 2 HOUR)),
('seed-evt-lin-002', 'u_demo_lin', 1, 2, '星野 Air 轻薄笔记本', '数码', 'VIEW', 'SUCCESS', '初始化演示数据', DATE_SUB(NOW(), INTERVAL 3 HOUR)),
('seed-evt-lin-003', 'u_demo_lin', 1, 3, '云感 Pro 降噪耳机', '数码', 'VIEW', 'SUCCESS', '初始化演示数据', DATE_SUB(NOW(), INTERVAL 1 HOUR)),
('seed-evt-lin-004', 'u_demo_lin', 1, 1, '星野 X1 旗舰手机', '数码', 'FAVORITE', 'SUCCESS', '初始化演示数据', DATE_SUB(NOW(), INTERVAL 2 HOUR)),
('seed-evt-lin-005', 'u_demo_lin', 1, 3, '云感 Pro 降噪耳机', '数码', 'CART', 'SUCCESS', '初始化演示数据', DATE_SUB(NOW(), INTERVAL 1 HOUR)),
('seed-evt-lin-006', 'u_demo_lin', 1, 10, '逐风轻跃跑鞋', '运动', 'VIEW', 'SUCCESS', '初始化演示数据', DATE_SUB(NOW(), INTERVAL 4 HOUR)),
('seed-evt-chen-001', 'u_demo_chen', 2, 5, '山茶精华修护液', '美妆', 'VIEW', 'SUCCESS', '初始化演示数据', DATE_SUB(NOW(), INTERVAL 5 HOUR)),
('seed-evt-chen-002', 'u_demo_chen', 2, 5, '山茶精华修护液', '美妆', 'FAVORITE', 'SUCCESS', '初始化演示数据', DATE_SUB(NOW(), INTERVAL 5 HOUR)),
('seed-evt-chen-003', 'u_demo_chen', 2, 5, '山茶精华修护液', '美妆', 'CART', 'SUCCESS', '初始化演示数据', DATE_SUB(NOW(), INTERVAL 4 HOUR)),
('seed-evt-chen-004', 'u_demo_chen', 2, 8, '晨醒冷萃咖啡液', '食品', 'VIEW', 'SUCCESS', '初始化演示数据', DATE_SUB(NOW(), INTERVAL 2 HOUR));

-- 与广告平台预置广告对应的本地提交记录
INSERT INTO ad_submission (id, merchant_id, product_id, platform_campaign_id, campaign_name, creative_title, creative_subtitle, budget_total, billing_model, bid_amount, status, audit_remark, platform_message, created_at, updated_at) VALUES
(1, 1, 1, 1, '星野 X1 影像旗舰上市', '星野 X1 影像旗舰 · 夜景也清晰', '2 亿像素主摄 · 5500mAh 长续航 · 24 期免息', 5000.0000, 'CPM', 60.0000, 'ACTIVE', '素材信息完整，审核通过', '初始化演示数据，状态与平台一致', DATE_SUB(NOW(), INTERVAL 6 DAY), DATE_SUB(NOW(), INTERVAL 5 DAY)),
(2, 1, 3, 2, '云感降噪耳机逍遥季', '云感 Pro 降噪耳机 · 一戴入静', '48dB 深度降噪，把通勤路变成安静角落', 3000.0000, 'CPC', 1.5000, 'ACTIVE', '审核通过', '初始化演示数据，状态与平台一致', DATE_SUB(NOW(), INTERVAL 6 DAY), DATE_SUB(NOW(), INTERVAL 5 DAY)),
(3, 2, 5, 3, '山茶精华修护液换季焕新', '山茶精华修护液 · 7 天稳住屏障', '换季不泛红，敏感肌也能安心修护', 4000.0000, 'CPM', 70.0000, 'ACTIVE', '审核通过', '初始化演示数据，状态与平台一致', DATE_SUB(NOW(), INTERVAL 5 DAY), DATE_SUB(NOW(), INTERVAL 4 DAY)),
(4, 3, 8, 4, '晨醒冷萃咖啡提神计划', '晨醒冷萃咖啡液 · 3 秒一杯清醒', '0 糖 0 脂，冷萃 12 小时，冰水即溶', 2500.0000, 'CPC', 1.2000, 'ACTIVE', '审核通过', '初始化演示数据，状态与平台一致', DATE_SUB(NOW(), INTERVAL 5 DAY), DATE_SUB(NOW(), INTERVAL 4 DAY)),
(5, 4, 10, 5, '逐风轻跃跑鞋新品', '轻跃跑鞋 · 把每一步跑成风', '单只仅 198g，回弹推进，轻盈开跑', 3600.0000, 'CPC', 1.6000, 'ACTIVE', '审核通过', '初始化演示数据，状态与平台一致', DATE_SUB(NOW(), INTERVAL 4 DAY), DATE_SUB(NOW(), INTERVAL 40 HOUR)),
(6, 1, 2, 6, '星野 Air 轻薄本开学季', '星野 Air 轻薄本 · 轻装出发', '1.09kg 全金属机身，2.8K 高刷屏，学习办公都从容', 6000.0000, 'CPM', 50.0000, 'PENDING', NULL, '初始化演示数据，等待平台审核', DATE_SUB(NOW(), INTERVAL 2 HOUR), DATE_SUB(NOW(), INTERVAL 2 HOUR)),
(7, 2, 6, 7, '奶油肌气垫新品首发', '奶油肌气垫 · 像天生好皮肤', '轻拍即融，遮瑕不假面，持妆 12 小时', 3200.0000, 'CPC', 1.8000, 'PENDING', NULL, '初始化演示数据，等待平台审核', DATE_SUB(NOW(), INTERVAL 5 HOUR), DATE_SUB(NOW(), INTERVAL 5 HOUR)),
(8, 3, 9, 8, '晨醒挂耳咖啡礼盒', '晨醒挂耳咖啡礼盒 · 把咖啡馆装进口袋', '五种产地风味，一盒喝遍世界', 2000.0000, 'CPC', 1.1000, 'REJECTED', '素材主图不够清晰，请更换为礼盒实拍图后重新提交。', '初始化演示数据，平台已驳回', DATE_SUB(NOW(), INTERVAL 2 DAY), DATE_SUB(NOW(), INTERVAL 1 DAY)),
(9, 1, 4, 9, '星野 Watch S 运动健康季', '星野 Watch S · 把健康戴在腕上', '双频 GPS · 血氧心率监测 · 14 天续航', 4500.0000, 'CPM', 55.0000, 'APPROVED', '审核通过，等待投放商启动', '初始化演示数据，等待广告主启动', DATE_SUB(NOW(), INTERVAL 1 DAY), DATE_SUB(NOW(), INTERVAL 3 HOUR));
