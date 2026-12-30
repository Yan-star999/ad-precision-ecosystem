package com.adcloud.common.media;

import com.adcloud.common.db.Db;
import com.adcloud.common.integration.PlatformClient;
import com.google.gson.JsonArray;
import com.google.gson.JsonElement;
import com.google.gson.JsonObject;

import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * 媒体站点侧广告请求与事件回传的公共流程。
 * 只通过广告平台开放接口通信；广告请求/事件的本地日志保存在各媒体站自己的数据库。
 *
 * 媒体站数据库需要包含:
 *   ad_request_log(platform_request_id, user_key, slot_code, page_label, result_status, campaign_ids, error_message, created_at)
 *   ad_event_log(event_type, platform_request_id, campaign_id, event_id, result_status, response_message, created_at)
 */
public final class MediaAdService {

    private MediaAdService() {
    }

    public static AdResult serve(String slotCode, String uid, String pageLabel, String context, int count) {
        if (uid == null || uid.isBlank()) {
            return AdResult.noUid(slotCode);
        }
        PlatformClient.ApiResponse api = PlatformClient.serve(uid, slotCode, count, context);
        if (!api.ok()) {
            AdResult failure = AdResult.failure(slotCode, api.messageText());
            logRequest(null, uid, slotCode, pageLabel, "FAILED", "", api.messageText());
            return failure;
        }
        try {
            JsonObject data = api.data == null ? new JsonObject() : api.data;
            AdResult result = new AdResult();
            result.hasUid = true;
            result.called = true;
            result.slotCode = slotCode;
            result.requestId = data.has("requestId") && !data.get("requestId").isJsonNull() ? data.get("requestId").getAsString() : "";
            result.ads = toStringMaps(data.has("ads") && data.get("ads").isJsonArray() ? data.getAsJsonArray("ads") : new JsonArray());
            result.topInterests = toStringMaps(data.has("topInterests") && data.get("topInterests").isJsonArray()
                    ? data.getAsJsonArray("topInterests") : new JsonArray());
            StringBuilder ids = new StringBuilder();
            for (Map<String, String> ad : result.ads) {
                if (ids.length() > 0) {
                    ids.append(",");
                }
                ids.append(ad.getOrDefault("campaignId", ""));
            }
            logRequest(result.requestId, uid, slotCode, pageLabel, result.ads.isEmpty() ? "EMPTY" : "MATCHED",
                    ids.toString(), "");
            return result;
        } catch (Exception e) {
            AdResult failure = AdResult.failure(slotCode, "广告返回数据解析失败");
            logRequest(null, uid, slotCode, pageLabel, "FAILED", "", "广告返回数据解析失败");
            return failure;
        }
    }

    public static PlatformClient.ApiResponse reportImpression(String requestId, long campaignId) {
        String eventId = "imp-" + requestId + "-" + campaignId;
        PlatformClient.ApiResponse api = PlatformClient.impression(requestId, campaignId, eventId, System.currentTimeMillis());
        logEvent("IMPRESSION", requestId, campaignId, eventId, api);
        return api;
    }

    public static PlatformClient.ApiResponse reportClick(String requestId, long campaignId) {
        String eventId = "clk-" + requestId + "-" + campaignId;
        PlatformClient.ApiResponse api = PlatformClient.click(requestId, campaignId, eventId, System.currentTimeMillis());
        logEvent("CLICK", requestId, campaignId, eventId, api);
        return api;
    }

    private static void logRequest(String platformRequestId, String uid, String slotCode, String pageLabel,
                                   String status, String campaignIds, String errorMessage) {
        try {
            Db.update("INSERT INTO ad_request_log (platform_request_id, user_key, slot_code, page_label, result_status, " +
                            "campaign_ids, error_message, created_at) VALUES (?,?,?,?,?,?,?,?)",
                    platformRequestId, uid, slotCode, pageLabel, status, campaignIds, truncate(errorMessage, 255), LocalDateTime.now());
        } catch (Exception ignored) {
            // 本地日志失败不影响媒体页面广告展示
        }
    }

    private static void logEvent(String eventType, String requestId, long campaignId, String eventId,
                                 PlatformClient.ApiResponse api) {
        try {
            String status = api.ok() ? "SUCCESS" : "FAILED";
            Db.update("INSERT INTO ad_event_log (event_type, platform_request_id, campaign_id, event_id, result_status, " +
                            "response_message, created_at) VALUES (?,?,?,?,?,?,?) " +
                            "ON DUPLICATE KEY UPDATE result_status=VALUES(result_status), response_message=VALUES(response_message), " +
                            "created_at=VALUES(created_at)",
                    eventType, requestId, campaignId, eventId, status, truncate(api.messageText(), 255), LocalDateTime.now());
        } catch (Exception ignored) {
            // 事件日志仅用于媒体本地排障
        }
    }

    private static List<Map<String, String>> toStringMaps(JsonArray array) {
        List<Map<String, String>> result = new ArrayList<>();
        if (array == null) {
            return result;
        }
        for (JsonElement el : array) {
            if (!el.isJsonObject()) {
                continue;
            }
            Map<String, String> map = new LinkedHashMap<>();
            for (Map.Entry<String, JsonElement> entry : el.getAsJsonObject().entrySet()) {
                JsonElement value = entry.getValue();
                map.put(entry.getKey(), value == null || value.isJsonNull() ? "" : value.getAsString());
            }
            result.add(map);
        }
        return result;
    }

    private static String truncate(String value, int max) {
        if (value == null) {
            return "";
        }
        return value.length() <= max ? value : value.substring(0, max);
    }
}
