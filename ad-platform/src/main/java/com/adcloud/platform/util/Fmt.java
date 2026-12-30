package com.adcloud.platform.util;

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
        BigDecimal abs = n.abs();
        if (abs.compareTo(new BigDecimal("10000")) >= 0) {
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
        String s = String.valueOf(value);
        try {
            return LocalDateTime.parse(s.replace(' ', 'T'));
        } catch (Exception e) {
            return null;
        }
    }

    public static LocalDateTime now() {
        return LocalDateTime.now();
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
}
