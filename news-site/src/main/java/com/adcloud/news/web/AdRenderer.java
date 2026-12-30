package com.adcloud.news.web;

import com.adcloud.common.media.AdResult;
import com.adcloud.common.util.Html;

import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.util.Map;

/**
 * 晨星新闻的广告位渲染。广告数据全部来自广告平台开放接口，
 * 本媒体不读取广告平台数据库；曝光和点击由媒体服务端回传。
 */
public final class AdRenderer {

    private AdRenderer() {
    }

    public static String topBanner(AdResult result, String ctx) {
        if (result == null) {
            return placeholder(null, "top");
        }
        if (!result.hasAds()) {
            return placeholder(result, "top");
        }
        Map<String, String> ad = result.ads.get(0);
        String click = clickUrl(ctx, result.requestId, ad);
        StringBuilder sb = new StringBuilder();
        sb.append("<div class=\"news-ad news-ad-top\" data-ad-impression=\"1\" data-request-id=\"")
                .append(Html.attr(result.requestId)).append("\" data-campaign-id=\"").append(Html.attr(ad.get("campaignId")))
                .append("\" data-imp-url=\"").append(Html.attr(ctx + "/api/ad/impression")).append("\">");
        sb.append("<span class=\"ad-badge\">AD</span>");
        sb.append("<a class=\"news-ad-top-card\" href=\"").append(Html.attr(click))
                .append("\" target=\"_blank\" rel=\"noopener sponsored\">");
        sb.append("<div class=\"news-ad-top-copy\">");
        sb.append("<span class=\"ad-reason\">兴趣匹配 · ").append(Html.esc(ad.get("category"))).append("</span>");
        sb.append("<h3>").append(Html.esc(ad.get("title"))).append("</h3>");
        sb.append("<p>").append(Html.esc(ad.get("subtitle"))).append("</p>");
        sb.append("<div class=\"ad-top-meta\"><span>").append(Html.esc(ad.get("merchantName")))
                .append("</span><span class=\"ad-cta\">了解详情 <b>→</b></span></div>");
        sb.append("</div>");
        if (ad.get("imageUrl") != null && !ad.get("imageUrl").isEmpty()) {
            sb.append("<div class=\"news-ad-top-media\"><img src=\"").append(Html.attr(ad.get("imageUrl")))
                    .append("\" alt=\"广告素材\"></div>");
        }
        sb.append("</a></div>");
        return sb.toString();
    }

    public static String sidebar(AdResult result, String ctx) {
        if (result == null) {
            return placeholder(null, "side");
        }
        if (!result.hasAds()) {
            return placeholder(result, "side");
        }
        Map<String, String> ad = result.ads.get(0);
        String click = clickUrl(ctx, result.requestId, ad);
        StringBuilder sb = new StringBuilder();
        sb.append("<div class=\"news-ad news-ad-side\" data-ad-impression=\"1\" data-request-id=\"")
                .append(Html.attr(result.requestId)).append("\" data-campaign-id=\"").append(Html.attr(ad.get("campaignId")))
                .append("\" data-imp-url=\"").append(Html.attr(ctx + "/api/ad/impression")).append("\">");
        sb.append("<div class=\"ad-side-head\"><span class=\"ad-badge\">AD</span><span class=\"ad-reason\">兴趣匹配 · ")
                .append(Html.esc(ad.get("category"))).append("</span></div>");
        sb.append("<a class=\"news-ad-side-card\" href=\"").append(Html.attr(click))
                .append("\" target=\"_blank\" rel=\"noopener sponsored\">");
        if (ad.get("imageUrl") != null && !ad.get("imageUrl").isEmpty()) {
            sb.append("<div class=\"news-ad-side-media\"><img src=\"").append(Html.attr(ad.get("imageUrl")))
                    .append("\" alt=\"广告素材\"></div>");
        }
        sb.append("<div class=\"news-ad-side-body\">");
        sb.append("<h3>").append(Html.esc(ad.get("title"))).append("</h3>");
        sb.append("<p>").append(Html.esc(ad.get("subtitle"))).append("</p>");
        sb.append("<div class=\"ad-side-foot\"><span>").append(Html.esc(ad.get("merchantName")))
                .append("</span><b>查看商品 →</b></div>");
        sb.append("</div></a></div>");
        return sb.toString();
    }

    private static String placeholder(AdResult result, String variant) {
        String title;
        String desc;
        if (result != null && !result.hasUid) {
            title = "关联电商身份，解锁专属广告";
            desc = "在顶部输入电商访客标识，或从星选商城商品页点击「去媒体看专属广告」。平台只会返回与你的浏览兴趣匹配的在投广告。";
        } else if (result != null && result.error != null) {
            title = "广告服务暂时不可用";
            desc = "媒体已向广告平台请求广告，但暂时没有收到有效响应，请稍后刷新。";
        } else if (result != null && result.hasAds() == false && result.hasUid) {
            title = "暂时没有匹配你的在投广告";
            desc = "当前兴趣：" + (result.topSummary().isEmpty() ? "暂无兴趣记录" : result.topSummary())
                    + "。可以到星选商城再浏览几件商品，稍后再来看看。";
        } else {
            title = "精准广告位";
            desc = "关联电商身份后，这里会展示与你浏览兴趣匹配的广告。";
        }
        if ("top".equals(variant)) {
            return "<div class=\"news-ad news-ad-top news-ad-empty\"><span class=\"ad-badge ad-badge-light\">AD</span>"
                    + "<div class=\"ad-empty-copy\"><b>" + Html.esc(title) + "</b><p>" + Html.esc(desc) + "</p></div></div>";
        }
        return "<div class=\"news-ad news-ad-side news-ad-empty\"><div class=\"ad-side-head\"><span class=\"ad-badge ad-badge-light\">AD</span></div>"
                + "<div class=\"ad-empty-copy\"><b>" + Html.esc(title) + "</b><p>" + Html.esc(desc) + "</p></div></div>";
    }

    private static String clickUrl(String ctx, String requestId, Map<String, String> ad) {
        return ctx + "/go?requestId=" + URLEncoder.encode(requestId == null ? "" : requestId, StandardCharsets.UTF_8)
                + "&campaignId=" + URLEncoder.encode(ad.getOrDefault("campaignId", ""), StandardCharsets.UTF_8);
    }
}
