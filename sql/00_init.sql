-- =====================================================================
-- ADPULSE 多站点广告精准投放生态圈 · 数据库初始化（第 0 步）
-- 以 MySQL 管理员（root）身份执行本文件，再依次执行 01~05 号脚本。
--
-- 说明：
--   1. 五个站点各用一个独立数据库，彼此不建立跨库外键，也不共享业务表。
--   2. 应用默认使用 adcloud / adcloud123 连接数据库，可在各站点
--      application.properties 中修改，或通过 DB_USERNAME / DB_PASSWORD 环境变量覆盖。
--   3. 如果 adcloud 用户已存在且密码不同，请修改各站点配置或手动调整用户密码。
-- =====================================================================
CREATE DATABASE IF NOT EXISTS `adcloud_platform`  DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE DATABASE IF NOT EXISTS `adcloud_ecommerce` DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE DATABASE IF NOT EXISTS `adcloud_news`      DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE DATABASE IF NOT EXISTS `adcloud_feed`      DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE DATABASE IF NOT EXISTS `adcloud_video`     DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

CREATE USER IF NOT EXISTS 'adcloud'@'localhost' IDENTIFIED BY 'adcloud123';
CREATE USER IF NOT EXISTS 'adcloud'@'127.0.0.1' IDENTIFIED BY 'adcloud123';

GRANT ALL PRIVILEGES ON `adcloud_platform`.*  TO 'adcloud'@'localhost';
GRANT ALL PRIVILEGES ON `adcloud_ecommerce`.* TO 'adcloud'@'localhost';
GRANT ALL PRIVILEGES ON `adcloud_news`.*      TO 'adcloud'@'localhost';
GRANT ALL PRIVILEGES ON `adcloud_feed`.*      TO 'adcloud'@'localhost';
GRANT ALL PRIVILEGES ON `adcloud_video`.*     TO 'adcloud'@'localhost';

GRANT ALL PRIVILEGES ON `adcloud_platform`.*  TO 'adcloud'@'127.0.0.1';
GRANT ALL PRIVILEGES ON `adcloud_ecommerce`.* TO 'adcloud'@'127.0.0.1';
GRANT ALL PRIVILEGES ON `adcloud_news`.*      TO 'adcloud'@'127.0.0.1';
GRANT ALL PRIVILEGES ON `adcloud_feed`.*      TO 'adcloud'@'127.0.0.1';
GRANT ALL PRIVILEGES ON `adcloud_video`.*     TO 'adcloud'@'127.0.0.1';

FLUSH PRIVILEGES;

-- 接下来请执行：
--   mysql -u root -p < sql/01_ad_platform.sql
--   mysql -u root -p < sql/02_ecommerce.sql
--   mysql -u root -p < sql/03_news.sql
--   mysql -u root -p < sql/04_feed.sql
--   mysql -u root -p < sql/05_video.sql
