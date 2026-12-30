package com.adcloud.platform.util;

public final class Html {

    private Html() {
    }

    public static String esc(Object value) {
        if (value == null) {
            return "";
        }
        String s = String.valueOf(value);
        StringBuilder out = new StringBuilder(s.length() + 16);
        for (int i = 0; i < s.length(); i++) {
            char c = s.charAt(i);
            switch (c) {
                case '&':
                    out.append("&amp;");
                    break;
                case '<':
                    out.append("&lt;");
                    break;
                case '>':
                    out.append("&gt;");
                    break;
                case '"':
                    out.append("&quot;");
                    break;
                case '\'':
                    out.append("&#39;");
                    break;
                default:
                    out.append(c);
            }
        }
        return out.toString();
    }

    public static String attr(Object value) {
        return esc(value);
    }

    public static String nl2br(Object value) {
        return esc(value).replace("\r\n", "\n").replace("\n", "<br/>");
    }

    public static String truncate(Object value, int max) {
        if (value == null) {
            return "";
        }
        String s = String.valueOf(value);
        return s.length() <= max ? s : s.substring(0, Math.max(0, max - 1)) + "…";
    }
}
