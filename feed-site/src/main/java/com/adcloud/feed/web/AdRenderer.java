package com.adcloud.feed.web;

import com.adcloud.common.media.AdResult;
import com.adcloud.common.util.Html;

import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.util.Map;

/**
 * 闪光信息流广告位渲染：以原生信息流卡片形式展示，只接收广告平台返回的匹配结果。
 */
public final class AdRenderer {

    private AdRenderer() {
    }

    public static String inlineAd(AdResult result, String ctx) {
        if (result == null) {
            return placeholder(null);
        }
        if (!result.hasAds()) {
            return placeholder(result);
        }
        Map<String, String> ad = result.ads.get(0);
        String click = ctx + "/go?requestId=" + URLEncoder.encode(result.requestId == null ? "" : result.requestId, StandardCharsets.UTF_8)
                + "&campaignId=" + URLEncoder.encode(ad.getOrDefault("campaignId", ""), StandardCharsets.UTF_8);
        StringBuilder sb = new StringBuilder();
        sb.append("<article class=\"post-card ad-post\" data-ad-impression=\"1\" data-request-id=\"")
                .append(Html.attr(result.requestId)).append("\" data-campaign-id=\"").append(Html.attr(ad.get("campaignId")))
                .append("\" data-imp-url=\"").append(Html.attr(ctx + "/api/ad/impression")).append("\">");
        sb.append("<div class=\"post-head\"><span class=\"avatar ad-avatar\">AD</span>")
                .append("<div class=\"post-author\"><b>闪光推广</b><span>广告 · 兴趣匹配推荐</span></div>")
                .append("<span class=\"ad-chip\">广告</span></div>");
        sb.append("<a class=\"ad-post-link\" href=\"").append(Html.attr(click)).append("\" target=\"_blank\" rel=\"noopener sponsored\">");
        sb.append("<div class=\"ad-post-copy\"><span class=\"ad-reason\">兴趣匹配 · ").append(Html.esc(ad.get("category"))).append("</span>");
        sb.append("<h3>").append(Html.esc(ad.get("title"))).append("</h3>");
        sb.append("<p>").append(Html.esc(ad.get("subtitle"))).append("</p></div>");
        if (ad.get("imageUrl") != null && !ad.get("imageUrl").isEmpty()) {
            sb.append("<div class=\"post-image ad-post-image\"><img src=\"").append(Html.attr(ad.get("imageUrl")))
                    .append("\" alt=\"广告素材\"></div>");
        }
        sb.append("<div class=\"ad-post-foot\"><span>").append(Html.esc(ad.get("merchantName")))
                .append("</span><b>了解详情 <i>→</i></b></div>");
        sb.append("</a></article>");
        return sb.toString();
    }

    private static String placeholder(AdResult result) {
        String title;
        String desc;
        if (result != null && !result.hasUid) {
            title = "关联电商身份，查看专属信息流广告";
            desc = "在顶部输入星选商城访客标识，或从商城商品页点击「去媒体看专属广告」。平台只会返回与你兴趣匹配的广告。";
        } else if (result != null && result.error != null) {
            title = "广告服务暂时不可用";
            desc = "闪光已经向广告平台请求广告，但暂时没有收到响应，请稍后刷新。";
        } else if (result != null) {
            title = "暂时没有匹配你的在投广告";
            desc = "当前兴趣：" + (result.topSummary().isEmpty() ? "暂无兴趣记录" : result.topSummary()) + "。去星选商城再逛逛，稍后回来看看。";
        } else {
            title = "信息流广告位";
            desc = "关联电商身份后，这里会出现与你兴趣相关的原生广告。";
        }
        return "<article class=\"post-card ad-post ad-post-empty\">"
                + "<div class=\"post-head\"><span class=\"avatar ad-avatar\">AD</span>"
                + "<div class=\"post-author\"><b>闪光推广</b><span>信息流广告位</span></div></div>"
                + "<div class=\"ad-empty-copy\"><b>" + Html.esc(title) + "</b><p>" + Html.esc(desc) + "</p></div>"
                + "</article>";
    }
}
