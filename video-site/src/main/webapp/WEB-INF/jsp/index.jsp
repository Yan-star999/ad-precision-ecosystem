<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="java.util.*, com.adcloud.common.util.Fmt, com.adcloud.common.util.Html, com.adcloud.common.media.AdResult, com.adcloud.video.web.AdRenderer" %>
<%
    Map<String, Object> featured = (Map<String, Object>) request.getAttribute("featured");
    List<Map<String, Object>> videos = (List<Map<String, Object>>) request.getAttribute("videos");
    List<Map<String, Object>> ranking = (List<Map<String, Object>>) request.getAttribute("ranking");
    AdResult prerollAd = (AdResult) request.getAttribute("prerollAd");
    String ctx = request.getContextPath();
    String platformBase = request.getAttribute("platformBase") == null ? "" : String.valueOf(request.getAttribute("platformBase"));
%>
<jsp:include page="/WEB-INF/jsp/fragments/head.jspf"/>
<jsp:include page="/WEB-INF/jsp/fragments/masthead.jspf"/>
<main class="v-main">
    <div class="v-wrap">
        <section class="v-hero">
            <div class="player-shell">
                <div class="player-frame">
                    <%= AdRenderer.preroll(prerollAd, ctx) %>
                </div>
            </div>
            <div class="v-hero-copy">
                <span class="v-kicker">Screen · Short Video</span>
                <h1>每一帧，<br>都为你<em>而来</em>。</h1>
                <p>映界是一个独立的短视频媒体站点。你在这里看到的前贴片广告，由广告平台根据你在星选商城的浏览兴趣实时匹配；内容与广告，各自独立运营。</p>
                <% if (featured != null) { %>
                <div class="hero-feature-card">
                    <div class="hero-feature-poster"></div>
                    <div class="hero-feature-body">
                        <b>正在放映 · <%= Html.esc(featured.get("title")) %></b>
                        <span>@<%= Html.esc(featured.get("creator")) %> · <%= Html.esc(featured.get("category")) %> · <%= Fmt.compact(featured.get("plays")) %> 次播放</span>
                        <em>本页视频以内容海报形式展示</em>
                    </div>
                </div>
                <% } %>
                <div class="hero-badges">
                    <span class="hero-badge">广告位 <b>video_preroll</b></span>
                    <span class="hero-badge">曝光/点击 <b>服务端回传</b></span>
                    <span class="hero-badge">数据存储 <b>独立数据库</b></span>
                </div>
            </div>
        </section>

        <div class="v-layout">
            <section id="videos">
                <div class="v-section-head">
                    <h2>正在热播</h2>
                    <span><%= videos == null ? 0 : videos.size() %> 条短视频 · 按播放量排序</span>
                </div>
                <% if (videos == null || videos.isEmpty()) { %>
                <div class="v-panel">
                    <div class="v-panel-title" style="justify-content:center">暂无短视频</div>
                    <p class="v-panel-sub" style="text-align:center;margin-top:8px">映界的内容库还没有视频，稍后再来。</p>
                </div>
                <% } else { %>
                <div class="v-grid">
                    <% for (Map<String, Object> v : videos) {
                        String posterKey = String.valueOf(v.get("poster_key"));
                        String category = String.valueOf(v.get("category"));
                        int seconds = ((Number) v.get("duration_seconds")).intValue();
                    %>
                    <article class="v-card" title="<%= Html.attr(v.get("title")) %>">
                        <div class="v-poster vk-<%= Html.attr(posterKey) %>">
                            <span class="v-watermark"><%= Html.esc(category.substring(0, 1)) %></span>
                            <span class="v-top-badge"><%= Html.esc(category) %></span>
                            <span class="v-play" aria-hidden="true">▶</span>
                            <div class="v-poster-shade"></div>
                            <div class="v-meta">
                                <b><%= Html.esc(v.get("title")) %></b>
                                <span>@<%= Html.esc(v.get("creator")) %> · <%= String.format("%d:%02d", seconds / 60, seconds % 60) %> · <%= Fmt.compact(v.get("likes")) %> 赞</span>
                            </div>
                        </div>
                    </article>
                    <% } %>
                </div>
                <% } %>
            </section>

            <aside class="v-side" id="hot">
                <section class="v-panel">
                    <div class="v-panel-title"><span class="bolt">✦</span> 热播榜</div>
                    <p class="v-panel-sub">此刻播放量最高的短视频</p>
                    <div class="v-rank">
                        <% int rankNo = 0; for (Map<String, Object> v : ranking) { rankNo++; %>
                        <div class="v-rank-item">
                            <span class="v-rank-no"><%= String.format("%02d", rankNo) %></span>
                            <span class="v-rank-thumb vk-<%= Html.attr(v.get("poster_key")) %>"></span>
                            <div class="v-rank-body">
                                <b><%= Html.esc(v.get("title")) %></b>
                                <span>@<%= Html.esc(v.get("creator")) %> · <%= Fmt.compact(v.get("plays")) %> 播放</span>
                            </div>
                        </div>
                        <% } %>
                    </div>
                </section>

                <section class="v-note">
                    <b>前贴片，为什么刚刚好？</b>
                    <p>映界的播放器在用户进入页面时，携带访客标识向广告平台请求前贴片。平台按兴趣分类匹配在投广告，并记录媒体回传的曝光与点击；映界自身不保存用户的电商浏览行为。</p>
                    <% if (!platformBase.isEmpty()) { %>
                    <a target="_blank" rel="noopener" href="<%= Html.attr(platformBase) %>/login?role=SLOT_PROVIDER">广告位提供者后台 · 查看收益 ↗</a>
                    <% } %>
                </section>
            </aside>
        </div>
    </div>
</main>
<jsp:include page="/WEB-INF/jsp/fragments/footer.jspf"/>
