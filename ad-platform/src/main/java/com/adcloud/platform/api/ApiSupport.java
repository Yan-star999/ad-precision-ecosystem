package com.adcloud.platform.api;

import com.google.gson.Gson;
import com.google.gson.GsonBuilder;
import com.google.gson.JsonArray;
import com.google.gson.JsonElement;
import com.google.gson.JsonObject;
import com.google.gson.JsonParser;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;
import java.math.BigDecimal;
import java.nio.charset.StandardCharsets;
import java.util.Map;

/**
 * 平台开放接口统一响应格式:
 * {"success":true,"code":"OK","message":"ok","data":{...}}
 */
public final class ApiSupport {

    public static final Gson GSON = new GsonBuilder().serializeNulls().create();

    private ApiSupport() {
    }

    public static void success(HttpServletResponse response, Object data) throws IOException {
        JsonObject root = new JsonObject();
        root.addProperty("success", true);
        root.addProperty("code", "OK");
        root.addProperty("message", "ok");
        root.add("data", GSON.toJsonTree(data));
        write(response, 200, root);
    }

    public static void error(HttpServletResponse response, int status, String code, String message) throws IOException {
        JsonObject root = new JsonObject();
        root.addProperty("success", false);
        root.addProperty("code", code);
        root.addProperty("message", message);
        root.add("data", GSON.toJsonTree(null));
        write(response, status, root);
    }

    private static void write(HttpServletResponse response, int status, JsonObject root) throws IOException {
        response.setStatus(status);
        response.setCharacterEncoding(StandardCharsets.UTF_8.name());
        response.setContentType("application/json;charset=UTF-8");
        response.getWriter().write(GSON.toJson(root));
    }

    public static JsonObject body(HttpServletRequest request) throws ApiException {
        if (request instanceof HttpServletRequestWithBody wrapper) {
            return parseJson(wrapper.getBodyString());
        }
        try {
            return parseJson(request.getReader().lines().reduce("", (a, b) -> a + b));
        } catch (IOException e) {
            throw new ApiException(400, "BAD_BODY", "无法读取请求体");
        }
    }

    public static JsonObject parseJson(String raw) throws ApiException {
        try {
            JsonElement el = new JsonParser().parse(raw);
            if (el == null || !el.isJsonObject()) {
                throw new ApiException(400, "BAD_JSON", "请求体必须是 JSON 对象");
            }
            return el.getAsJsonObject();
        } catch (ApiException e) {
            throw e;
        } catch (Exception e) {
            throw new ApiException(400, "BAD_JSON", "JSON 解析失败");
        }
    }

    public static String string(JsonObject obj, String key) {
        try {
            JsonElement el = obj.get(key);
            return el == null || el.isJsonNull() ? "" : el.getAsString().trim();
        } catch (Exception e) {
            return "";
        }
    }

    public static String requireString(JsonObject obj, String key, int maxLength) throws ApiException {
        String v = string(obj, key);
        if (v.isEmpty()) {
            throw new ApiException(400, "MISSING_FIELD", "缺少字段: " + key);
        }
        if (v.length() > maxLength) {
            throw new ApiException(400, "FIELD_TOO_LONG", "字段过长: " + key);
        }
        return v;
    }

    public static long longValue(JsonObject obj, String key, long defaultValue) {
        try {
            JsonElement el = obj.get(key);
            return el == null || el.isJsonNull() ? defaultValue : el.getAsLong();
        } catch (Exception e) {
            return defaultValue;
        }
    }

    public static BigDecimal decimalValue(JsonObject obj, String key) throws ApiException {
        try {
            JsonElement el = obj.get(key);
            if (el == null || el.isJsonNull()) {
                throw new ApiException(400, "MISSING_FIELD", "缺少字段: " + key);
            }
            return new BigDecimal(el.getAsString().trim());
        } catch (ApiException e) {
            throw e;
        } catch (Exception e) {
            throw new ApiException(400, "BAD_NUMBER", "金额/数值格式错误: " + key);
        }
    }

    public static JsonObject object(JsonObject obj, String key) throws ApiException {
        JsonElement el = obj.get(key);
        if (el == null || !el.isJsonObject()) {
            throw new ApiException(400, "MISSING_FIELD", "缺少对象字段: " + key);
        }
        return el.getAsJsonObject();
    }

    public static JsonArray array(JsonObject obj, String key) throws ApiException {
        JsonElement el = obj.get(key);
        if (el == null || !el.isJsonArray()) {
            throw new ApiException(400, "MISSING_FIELD", "缺少数组字段: " + key);
        }
        return el.getAsJsonArray();
    }

    public static String requireUserKey(JsonObject body) throws ApiException {
        String userKey = requireString(body, "userKey", 64);
        if (!userKey.matches("[A-Za-z0-9_.@\\-]{1,64}")) {
            throw new ApiException(400, "BAD_USER_KEY", "用户标识格式不合法");
        }
        return userKey;
    }

    public static Map<String, Object> requireMemberType(Map<String, Object> member, String type) throws ApiException {
        if (member == null) {
            throw new ApiException(401, "UNAUTHENTICATED", "未鉴权");
        }
        if (!type.equals(member.get("type"))) {
            throw new ApiException(403, "MEMBER_TYPE_FORBIDDEN", "当前会员类型无权调用该接口");
        }
        return member;
    }

    public static boolean isHttpUrlOrPath(String value) {
        if (value == null || value.isEmpty() || value.length() > 500) {
            return false;
        }
        if (value.startsWith("/") && !value.startsWith("//")) {
            return !value.contains("\r") && !value.contains("\n");
        }
        String lower = value.toLowerCase();
        return (lower.startsWith("http://") || lower.startsWith("https://")) && !value.contains("\r") && !value.contains("\n");
    }

    public static class ApiException extends Exception {
        private final int status;
        private final String code;

        public ApiException(int status, String code, String message) {
            super(message);
            this.status = status;
            this.code = code;
        }

        public int getStatus() {
            return status;
        }

        public String getCode() {
            return code;
        }
    }
}
