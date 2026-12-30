package com.adcloud.common.util;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.sql.Timestamp;
import java.time.Instant;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import java.util.Date;

public final class Fmt {

    private static final DateTimeFormatter DATE_TIME = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm");
    private static final DateTimeFormatter DATE = DateTimeFormatter.ofPattern("yyyy-MM-dd");
    private static final DateTimeFormatter SHORT = DateTimeFormatter.ofPattern("MM-dd HH:mm");
    private static final DateTimeFormatter TIME = DateTimeFormatter.ofPattern("HH:mm");

    private Fmt() {
    }

    public static String money(Object value) {
        return decimal(value, 2);
    }

    public static String decimal(Object value, int scale) {
        if (value == null) {
            return "0." + "0".repeat(Math.max(1, scale));
        }
        try {
            return new BigDecimal(String.valueOf(value)).setScale(scale, RoundingMode.HALF_UP).toPlainString();
        } catch (Exception e) {
            return String.valueOf(value);
        }
    }

    public static String integer(Object value) {
        if (value == null) {
            return "0";
        }
        try {
            return new BigDecimal(String.valueOf(value)).setScale(0, RoundingMode.HALF_UP).toPlainString();
        } catch (Exception e) {
            return String.valueOf(value);
        }
    }

    public static String compact(Object value) {
        if (value == null) {
            return "0";
        }
        BigDecimal n;
        try {
            n = new BigDecimal(String.valueOf(value));
        } catch (Exception e) {
            return String.valueOf(value);
        }
        if (n.abs().compareTo(new BigDecimal("10000")) >= 0) {
            return n.divide(new BigDecimal("10000"), 1, RoundingMode.HALF_UP).stripTrailingZeros().toPlainString() + "万";
        }
        return integer(n);
    }

    public static String dateTime(Object value) {
        LocalDateTime dt = toDateTime(value);
        return dt == null ? "-" : DATE_TIME.format(dt);
    }

    public static String date(Object value) {
        LocalDateTime dt = toDateTime(value);
        return dt == null ? "-" : DATE.format(dt);
    }

    public static String shortDate(Object value) {
        LocalDateTime dt = toDateTime(value);
        return dt == null ? "-" : SHORT.format(dt);
    }

    public static String time(Object value) {
        LocalDateTime dt = toDateTime(value);
        return dt == null ? "-" : TIME.format(dt);
    }

    public static LocalDateTime toDateTime(Object value) {
        if (value == null) {
            return null;
        }
        if (value instanceof Timestamp ts) {
            return ts.toLocalDateTime();
        }
        if (value instanceof LocalDateTime ldt) {
            return ldt;
        }
        if (value instanceof Date d) {
            return Instant.ofEpochMilli(d.getTime()).atZone(ZoneId.systemDefault()).toLocalDateTime();
        }
        if (value instanceof LocalDate ld) {
            return ld.atStartOfDay();
        }
        try {
            return LocalDateTime.parse(String.valueOf(value).replace(' ', 'T'));
        } catch (Exception e) {
            return null;
        }
    }

    public static String pct(Object numerator, Object denominator) {
        if (numerator == null || denominator == null) {
            return "0.0";
        }
        BigDecimal n = new BigDecimal(String.valueOf(numerator));
        BigDecimal d = new BigDecimal(String.valueOf(denominator));
        if (d.compareTo(BigDecimal.ZERO) == 0) {
            return "0.0";
        }
        return n.multiply(new BigDecimal("100")).divide(d, 1, RoundingMode.HALF_UP).toPlainString();
    }

    public static String ctr(Object clicks, Object impressions) {
        return pct(clicks, impressions) + "%";
    }

    public static long number(Object value) {
        if (value == null) {
            return 0L;
        }
        try {
            return new BigDecimal(String.valueOf(value)).longValue();
        } catch (Exception e) {
            return 0L;
        }
    }

    /**
     * 相对时间：刚刚 / x 分钟前 / x 小时前 / x 天前。
     */
    public static String ago(Object value) {
        LocalDateTime dt = toDateTime(value);
        if (dt == null) {
            return "";
        }
        long minutes = java.time.Duration.between(dt, LocalDateTime.now()).toMinutes();
        if (minutes < 1) {
            return "刚刚";
        }
        if (minutes < 60) {
            return minutes + " 分钟前";
        }
        long hours = minutes / 60;
        if (hours < 24) {
            return hours + " 小时前";
        }
        return (hours / 24) + " 天前";
    }
}
