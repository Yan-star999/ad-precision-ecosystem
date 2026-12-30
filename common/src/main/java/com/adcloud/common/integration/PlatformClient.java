package com.adcloud.common.integration;

import com.adcloud.common.config.AppConfig;
import com.google.gson.Gson;
import com.google.gson.JsonArray;
import com.google.gson.JsonElement;
import com.google.gson.JsonObject;
import com.google.gson.JsonParser;

import javax.crypto.Mac;
import javax.crypto.spec.SecretKeySpec;
import java.math.BigDecimal;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.time.Duration;
import java.util.List;
import java.util.UUID;

/**
 * 站点与广告平台之间的 HTTP 客户端。
 * 只通过开放 API 通信，不访问广告平台数据库。
 *
 * 请求签名：
 *   canonical = METHOD + "\n" + rawPath + "\n" + timestamp + "\n" + nonce + "\n" + sha256Hex(body)
 *   signature = hex(HMAC-SHA256(apiSecret, canonical))
 */
public final class PlatformClient {

    private static final Gson GSON = new Gson();
    private static final HttpClient HTTP = HttpClient.newBuilder()
            .connectTimeout(Duration.ofSeconds(3))
            .version(HttpClient.Version.HTTP_1_1)
            .build();

    private PlatformClient() {
    }

    public static final class ApiResponse {
        public int httpStatus;
        public boolean success;
        public String code = "";
        public String message = "";
        public JsonObject data;

        public boolean ok() {
            return success;
        }

        public String codeText() {
            return code == null ? "" : code;
        }

        public String messageText() {
            return message == null || message.isEmpty() ? "请求失败" : message;
        }

        public static ApiResponse failure(String code, String message) {
            ApiResponse resp = new ApiResponse();
            resp.success = false;
            resp.code = code;
            resp.message = message;
            return resp;
        }
    }

    public static ApiResponse reportBehavior(String eventId, String userKey, String productId, String productName,
                                             String category, String eventType, long occurredAtMillis) {
        JsonObject body = new JsonObject();
        body.addProperty("eventId", eventId);
        body.addProperty("userKey", userKey);
        body.addProperty("productId", productId);
        body.addProperty("productName", productName);
        body.addProperty("category", category);
        body.addProperty("eventType", eventType);
        body.addProperty("occurredAt", occurredAtMillis);
        return post("/api/v1/behavior", body);
    }

    public static ApiResponse submitCampaign(long merchantId, String campaignName, String productId, String productName,
                                             String category, String title, String subtitle, String imageUrl,
                                             String landingUrl, BigDecimal budgetTotal, String billingModel,
                                             BigDecimal bidAmount) {
        JsonObject creative = new JsonObject();
        creative.addProperty("title", title);
        creative.addProperty("subtitle", subtitle == null ? "" : subtitle);
        creative.addProperty("imageUrl", imageUrl == null ? "" : imageUrl);
        creative.addProperty("landingUrl", landingUrl);
        JsonObject body = new JsonObject();
        body.addProperty("merchantId", merchantId);
        body.addProperty("campaignName", campaignName);
        body.addProperty("productId", productId);
        body.addProperty("productName", productName);
        body.addProperty("category", category);
        body.add("creative", creative);
        body.addProperty("budgetTotal", budgetTotal);
        body.addProperty("billingModel", billingModel);
        body.addProperty("bidAmount", bidAmount);
        return post("/api/v1/campaigns/submit", body);
    }

    public static ApiResponse fetchCampaignStatuses(long merchantId, List<Long> ids) {
        JsonObject body = new JsonObject();
        body.addProperty("merchantId", merchantId);
        JsonArray array = new JsonArray();
        for (Long id : ids) {
            if (id != null) {
                array.add(id);
            }
        }
        body.add("campaignIds", array);
        return post("/api/v1/campaigns/status", body);
    }

    public static ApiResponse serve(String userKey, String slotCode, int count, String context) {
        JsonObject body = new JsonObject();
        body.addProperty("userKey", userKey);
        body.addProperty("slotCode", slotCode);
        body.addProperty("count", count);
        body.addProperty("context", context == null ? "" : context);
        return post("/api/v1/ad/serve", body);
    }

    public static ApiResponse impression(String requestId, long campaignId, String eventId, long occurredAtMillis) {
        JsonObject body = new JsonObject();
        body.addProperty("requestId", requestId);
        body.addProperty("campaignId", campaignId);
        body.addProperty("eventId", eventId);
        body.addProperty("occurredAt", occurredAtMillis);
        return post("/api/v1/ad/impression", body);
    }

    public static ApiResponse click(String requestId, long campaignId, String eventId, long occurredAtMillis) {
        JsonObject body = new JsonObject();
        body.addProperty("requestId", requestId);
        body.addProperty("campaignId", campaignId);
        body.addProperty("eventId", eventId);
        body.addProperty("occurredAt", occurredAtMillis);
        return post("/api/v1/ad/click", body);
    }

    private static ApiResponse post(String path, JsonObject body) {
        String base = AppConfig.get("platform.base-url");
        String memberCode = AppConfig.get("member.code");
        String apiKey = AppConfig.get("member.api-key");
        String apiSecret = AppConfig.get("member.api-secret");
        if (base.isEmpty() || memberCode.isEmpty() || apiKey.isEmpty() || apiSecret.isEmpty()) {
            return ApiResponse.failure("CONFIG_ERROR", "站点的广告平台接入配置不完整，请检查 application.properties");
        }
        base = base.endsWith("/") ? base.substring(0, base.length() - 1) : base;
        try {
            URI uri = URI.create(base + path);
            String rawBody = GSON.toJson(body);
            byte[] bodyBytes = rawBody.getBytes(StandardCharsets.UTF_8);
            String timestamp = String.valueOf(System.currentTimeMillis());
            String nonce = UUID.randomUUID().toString();
            String canonical = "POST\n" + uri.getRawPath() + "\n" + timestamp + "\n" + nonce + "\n" + sha256Hex(bodyBytes);
            String signature = hmacHex(apiSecret, canonical);

            HttpRequest request = HttpRequest.newBuilder(uri)
                    .timeout(Duration.ofSeconds(8))
                    .header("Content-Type", "application/json;charset=UTF-8")
                    .header("Accept", "application/json")
                    .header("X-Member-Code", memberCode)
                    .header("X-Api-Key", apiKey)
                    .header("X-Timestamp", timestamp)
                    .header("X-Nonce", nonce)
                    .header("X-Signature", signature)
                    .POST(HttpRequest.BodyPublishers.ofString(rawBody, StandardCharsets.UTF_8))
                    .build();
            HttpResponse<String> response = HTTP.send(request, HttpResponse.BodyHandlers.ofString(StandardCharsets.UTF_8));
            return parse(response.statusCode(), response.body());
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
            return ApiResponse.failure("NETWORK_ERROR", "请求广告平台被中断");
        } catch (Exception e) {
            return ApiResponse.failure("NETWORK_ERROR", "无法连接广告平台，请确认广告平台已启动并检查 platform.base-url");
        }
    }

    private static ApiResponse parse(int httpStatus, String raw) {
        ApiResponse result = new ApiResponse();
        result.httpStatus = httpStatus;
        if (raw == null || raw.isBlank()) {
            result.code = "EMPTY_RESPONSE";
            result.message = "广告平台返回空响应（HTTP " + httpStatus + "）";
            return result;
        }
        try {
            JsonElement rootEl = new JsonParser().parse(raw);
            if (!rootEl.isJsonObject()) {
                result.code = "BAD_RESPONSE";
                result.message = "广告平台返回了非 JSON 响应（HTTP " + httpStatus + "）";
                return result;
            }
            JsonObject root = rootEl.getAsJsonObject();
            result.success = root.has("success") && root.get("success").getAsBoolean();
            result.code = root.has("code") && !root.get("code").isJsonNull() ? root.get("code").getAsString() : "";
            result.message = root.has("message") && !root.get("message").isJsonNull() ? root.get("message").getAsString() : "";
            if (root.has("data") && root.get("data").isJsonObject()) {
                result.data = root.getAsJsonObject("data");
            }
            if (!result.success && httpStatus >= 200 && httpStatus < 300) {
                result.httpStatus = 400;
            }
            return result;
        } catch (Exception e) {
            result.success = false;
            result.code = "BAD_RESPONSE";
            result.message = "广告平台响应解析失败（HTTP " + httpStatus + "）";
            return result;
        }
    }

    private static byte[] hmac(String secret, String data) throws Exception {
        Mac mac = Mac.getInstance("HmacSHA256");
        mac.init(new SecretKeySpec(secret.getBytes(StandardCharsets.UTF_8), "HmacSHA256"));
        return mac.doFinal(data.getBytes(StandardCharsets.UTF_8));
    }

    private static String hmacHex(String secret, String data) throws Exception {
        return hex(hmac(secret, data));
    }

    private static String sha256Hex(byte[] bytes) throws Exception {
        return hex(MessageDigest.getInstance("SHA-256").digest(bytes));
    }

    private static String hex(byte[] bytes) {
        StringBuilder sb = new StringBuilder(bytes.length * 2);
        for (byte b : bytes) {
            sb.append(String.format("%02x", b));
        }
        return sb.toString();
    }
}
