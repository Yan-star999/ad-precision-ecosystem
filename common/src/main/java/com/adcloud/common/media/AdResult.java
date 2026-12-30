package com.adcloud.common.media;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * 一次广告位请求的结果，供媒体站点后台渲染与日志使用。
 */
public class AdResult {

    public boolean hasUid;
    public boolean called;
    public String requestId = "";
    public List<Map<String, String>> ads = new ArrayList<>();
    public List<Map<String, String>> topInterests = new ArrayList<>();
    public String error;
    public String slotCode = "";

    public boolean hasAds() {
        return ads != null && !ads.isEmpty();
    }

    public String topCategory() {
        if (topInterests == null || topInterests.isEmpty()) {
            return "";
        }
        return topInterests.get(0).getOrDefault("category", "");
    }

    public String topSummary() {
        StringBuilder sb = new StringBuilder();
        if (topInterests != null) {
            for (Map<String, String> item : topInterests) {
                if (sb.length() > 0) {
                    sb.append(" · ");
                }
                sb.append(item.get("category")).append(" ").append(item.get("weight"));
            }
        }
        return sb.toString();
    }

    public static AdResult noUid(String slotCode) {
        AdResult result = new AdResult();
        result.hasUid = false;
        result.slotCode = slotCode;
        return result;
    }

    public static AdResult failure(String slotCode, String message) {
        AdResult result = new AdResult();
        result.hasUid = true;
        result.called = true;
        result.slotCode = slotCode;
        result.error = message;
        return result;
    }

    public static Map<String, String> stringMap() {
        return new LinkedHashMap<>();
    }
}
