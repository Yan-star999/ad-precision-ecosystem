package com.adcloud.platform.service;

import com.adcloud.platform.db.Db;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.time.Instant;
import java.time.LocalDateTime;
import java.time.ZoneId;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;

/**
 * 用户兴趣档案：行为实时入档、兴趣权重维护与重建。
 * 权重约定: VIEW=1, SEARCH=0.5, FAVORITE=2, CART=3, PURCHASE=5。
 */
public final class InterestService {

    private InterestService() {
    }

    public static BigDecimal weightOf(String eventType) {
        if (eventType == null) {
            return BigDecimal.ZERO;
        }
        return switch (eventType.toUpperCase(Locale.ROOT)) {
            case "VIEW" -> new BigDecimal("1.0");
            case "SEARCH" -> new BigDecimal("0.5");
            case "FAVORITE" -> new BigDecimal("2.0");
            case "CART" -> new BigDecimal("3.0");
            case "PURCHASE" -> new BigDecimal("5.0");
            default -> BigDecimal.ZERO;
        };
    }

    public static boolean isEventType(String eventType) {
        return weightOf(eventType).compareTo(BigDecimal.ZERO) > 0;
    }

    /**
     * 实时记录行为并累加兴趣权重。同一 eventId 幂等。
     */
    public static Map<String, Object> recordBehavior(long memberId, String eventId, String userKey, String productId,
                                                     String productName, String category, String eventType,
                                                     long occurredAtMillis) throws Exception {
        BigDecimal weight = weightOf(eventType);
        if (weight.compareTo(BigDecimal.ZERO) <= 0) {
            throw new IllegalArgumentException("不支持的行为类型");
        }
        LocalDateTime occurredAt = LocalDateTime.now();
        if (occurredAtMillis > 0) {
            occurredAt = Instant.ofEpochMilli(occurredAtMillis).atZone(ZoneId.systemDefault()).toLocalDateTime();
        }
        LocalDateTime now = LocalDateTime.now();
        try (Connection conn = Db.open()) {
            conn.setAutoCommit(false);
            try {
                Map<String, Object> existing = null;
                try (PreparedStatement ps = conn.prepareStatement(
                        "SELECT id, member_id FROM user_behavior WHERE event_id = ? FOR UPDATE")) {
                    ps.setString(1, eventId);
                    try (ResultSet rs = ps.executeQuery()) {
                        if (rs.next()) {
                            existing = new LinkedHashMap<>();
                            existing.put("id", rs.getLong(1));
                            existing.put("member_id", rs.getLong(2));
                        }
                    }
                }
                if (existing != null) {
                    long existingMember = ((Number) existing.get("member_id")).longValue();
                    conn.commit();
                    if (existingMember != memberId) {
                        throw new IllegalArgumentException("eventId 已被其他会员使用");
                    }
                    return result(true, weight, category, userKey);
                }
                try (PreparedStatement ps = conn.prepareStatement(
                        "INSERT INTO user_behavior (event_id, user_key, member_id, product_id, product_name, category, " +
                                "event_type, weight, occurred_at, received_at) VALUES (?,?,?,?,?,?,?,?,?,?)")) {
                    ps.setString(1, eventId);
                    ps.setString(2, userKey);
                    ps.setLong(3, memberId);
                    ps.setString(4, productId);
                    ps.setString(5, productName);
                    ps.setString(6, category);
                    ps.setString(7, eventType.toUpperCase(Locale.ROOT));
                    ps.setBigDecimal(8, weight);
                    ps.setObject(9, occurredAt);
                    ps.setObject(10, now);
                    ps.executeUpdate();
                }
                try (PreparedStatement ps = conn.prepareStatement(
                        "INSERT INTO user_interest (user_key, category, weight, event_count, updated_at) " +
                                "VALUES (?,?,?,1,?) ON DUPLICATE KEY UPDATE weight = weight + VALUES(weight), " +
                                "event_count = event_count + 1, updated_at = VALUES(updated_at)")) {
                    ps.setString(1, userKey);
                    ps.setString(2, category);
                    ps.setBigDecimal(3, weight);
                    ps.setObject(4, now);
                    ps.executeUpdate();
                }
                conn.commit();
                return result(false, weight, category, userKey);
            } catch (Exception e) {
                conn.rollback();
                throw e;
            }
        }
    }

    private static Map<String, Object> result(boolean duplicate, BigDecimal weight, String category, String userKey) {
        Map<String, Object> data = new LinkedHashMap<>();
        data.put("duplicate", duplicate);
        data.put("eventWeight", weight);
        data.put("category", category);
        data.put("userKey", userKey);
        return data;
    }

    public static List<Map<String, Object>> topInterests(String userKey, int limit) {
        return Db.query("SELECT category, weight, event_count, updated_at FROM user_interest " +
                "WHERE user_key = ? AND weight > 0 ORDER BY weight DESC, updated_at DESC LIMIT ?", userKey, limit);
    }

    public static Map<String, Object> profileSummary(String userKey) {
        return Db.queryOne("SELECT user_key, COUNT(*) AS category_count, COALESCE(SUM(weight),0) AS total_weight, " +
                "MAX(updated_at) AS updated_at FROM user_interest WHERE user_key = ? GROUP BY user_key", userKey);
    }

    public static void setWeight(String userKey, String category, BigDecimal weight) {
        LocalDateTime now = LocalDateTime.now();
        try (Connection conn = Db.open()) {
            conn.setAutoCommit(false);
            try {
                try (PreparedStatement ps = conn.prepareStatement(
                        "INSERT INTO user_interest (user_key, category, weight, event_count, updated_at) " +
                                "VALUES (?,?,?,0,?) ON DUPLICATE KEY UPDATE weight = VALUES(weight), updated_at = VALUES(updated_at)")) {
                    ps.setString(1, userKey);
                    ps.setString(2, category);
                    ps.setBigDecimal(3, weight);
                    ps.setObject(4, now);
                    ps.executeUpdate();
                }
                conn.commit();
            } catch (Exception e) {
                conn.rollback();
                throw e;
            }
        } catch (SQLException e) {
            throw new Db.DataAccessException("更新兴趣失败: " + e.getMessage(), e);
        }
    }

    public static void delete(String userKey, String category) {
        Db.update("DELETE FROM user_interest WHERE user_key = ? AND category = ?", userKey, category);
    }

    /**
     * 根据历史行为重算某个用户的兴趣档案。会覆盖管理员手工调整过的权重。
     */
    public static int rebuild(String userKey) {
        try (Connection conn = Db.open()) {
            conn.setAutoCommit(false);
            try {
                try (PreparedStatement ps = conn.prepareStatement("DELETE FROM user_interest WHERE user_key = ?")) {
                    ps.setString(1, userKey);
                    ps.executeUpdate();
                }
                int inserted;
                try (PreparedStatement ps = conn.prepareStatement(
                        "INSERT INTO user_interest (user_key, category, weight, event_count, updated_at) " +
                                "SELECT user_key, category, ROUND(SUM(weight),2), COUNT(*), NOW() FROM user_behavior " +
                                "WHERE user_key = ? GROUP BY user_key, category")) {
                    ps.setString(1, userKey);
                    inserted = ps.executeUpdate();
                }
                conn.commit();
                return inserted;
            } catch (Exception e) {
                conn.rollback();
                throw e;
            }
        } catch (SQLException e) {
            throw new Db.DataAccessException("重建兴趣档案失败: " + e.getMessage(), e);
        }
    }

    public static String profileSnapshot(String userKey) {
        List<Map<String, Object>> rows = topInterests(userKey, 8);
        StringBuilder sb = new StringBuilder();
        for (Map<String, Object> row : rows) {
            if (sb.length() > 0) {
                sb.append(", ");
            }
            BigDecimal w = (BigDecimal) row.get("weight");
            sb.append(row.get("category")).append(":").append(w == null ? "0" : w.setScale(1, RoundingMode.HALF_UP).toPlainString());
        }
        return sb.length() > 450 ? sb.substring(0, 450) : sb.toString();
    }
}
