<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="java.util.*, java.time.*, java.time.format.*, com.adcloud.common.util.Fmt, com.adcloud.common.util.Html, com.adcloud.common.media.AdResult, com.adcloud.feed.web.AdRenderer" %>
<%
    List<Map<String, Object>> posts = (List<Map<String, Object>>) request.getAttribute("posts");
    List<Map<String, Object>> trends = (List<Map<String, Object>>) request.getAttribute("trends");
    AdResult inlineAd = (AdResult) request.getAttribute("inlineAd");
    String tab = String.valueOf(request.getAttribute("tab"));
    String ctx = request.getContextPath();
    String platformBase = request.getAttribute("platformBase") == null ? "" : String.valueOf(request.getAttribute("platformBase"));
    String today = LocalDate.now().format(DateTimeFormatter.ofPattern("M月d日 EEEE", Locale.CHINA));
    long maxHeat = 1;
    if (trends != null) {
        for (Map<String, Object> t : trends) {
            maxHeat = Math.max(maxHeat, Fmt.number(t.get("heat")));
        }
    }
    String adHtml = AdRenderer.inlineAd(inlineAd, ctx);
    boolean adPlaced = false;
%>
<jsp:include page="/WEB-INF/jsp/fragments/head.jspf"/>
<jsp:include page="/WEB-INF/jsp/fragments/masthead.jspf"/>
<main class="flash-wrap feed-shell">
    <aside class="feed-left">
        <div class="side-card">
            <div class="side-nav-title">Explore</div>
            <nav class="side-nav" aria-label="闪光侧边导航">
                <a class="active" href="<%= ctx %>/"><span class="ico">⌂</span>首页</a>
                <a href="#feed"><span class="ico">✦</span>发现</a>
                <a href="#trending"><span class="ico">↗</span>热搜</a>
                <a href="#trending"><span class="ico">#</span>话题</a>
            </nav>
        </div>
        <div class="side-card left-note">
            <b>广告也可以很合拍。</b>
            <p>闪光的信息流广告位由广告平台按访客兴趣返回，不展示无关素材。点击广告后会跳转到对应的商品页。</p>
            <% if (!platformBase.isEmpty()) { %>
            <a target="_blank" rel="noopener" href="<%= Html.attr(platformBase) %>/login?role=SLOT_PROVIDER">媒体合作方后台 ↗</a>
            <% } %>
        </div>
    </aside>

    <section class="feed-center" id="feed">
        <div class="feed-titlebar">
            <div>
                <h1>此刻，正在发生。</h1>
                <p>记录灵感、生活与每一个想分享的瞬间</p>
            </div>
            <span class="date"><%= Html.esc(today) %></span>
        </div>

        <div class="feed-tabs" aria-label="信息流排序">
            <a class="feed-tab <%= "recommend".equals(tab) ? "active" : "" %>" href="<%= ctx %>/">推荐</a>
            <a class="feed-tab <%= "latest".equals(tab) ? "active" : "" %>" href="<%= ctx %>/?tab=latest">最新</a>
            <a class="feed-tab <%= "hot".equals(tab) ? "active" : "" %>" href="<%= ctx %>/?tab=hot">热门</a>
        </div>

        <div class="feed-stream">
            <%
                if (posts == null || posts.isEmpty()) {
            %>
            <div class="post-card"><div class="ad-empty-copy"><b>还没有内容</b><p>闪光正在等待第一条分享。</p></div></div>
            <%
                } else {
                    for (int i = 0; i < posts.size(); i++) {
                        if (i == 2 && !adPlaced) {
            %>
            <%= adHtml %>
            <%
                            adPlaced = true;
                        }
                        Map<String, Object> p = posts.get(i);
                        String imageKey = p.get("image_key") == null ? "" : String.valueOf(p.get("image_key"));
                        int av = ((Number) p.get("id")).intValue() % 6;
            %>
            <article class="post-card">
                <div class="post-head">
                    <span class="avatar av-<%= av %>"><%= Html.esc(String.valueOf(p.get("author")).substring(0, 1)) %></span>
                    <div class="post-author">
                        <b><%= Html.esc(p.get("author")) %></b>
                        <span>@<%= Html.esc(p.get("handle")) %> · <%= Fmt.ago(p.get("posted_at")) %></span>
                    </div>
                    <span class="post-more" aria-hidden="true">···</span>
                </div>
                <div class="post-content">
                    <a class="topic" href="#trending">#<%= Html.esc(p.get("topic")) %>#</a>
                    <%= Html.esc(p.get("content")) %>
                </div>
                <% if (!imageKey.isEmpty()) { %>
                <div class="post-image pk-<%= Html.attr(imageKey) %>">
                    <span class="img-mark">#<%= Html.esc(p.get("topic")) %>#</span>
                </div>
                <% } %>
                <div class="post-actions">
                    <span class="post-action">
                        <svg viewBox="0 0 24 24"><path d="M17 2l4 4-4 4"/><path d="M3 11v-2a3 3 0 0 1 3-3h15"/><path d="M7 22l-4-4 4-4"/><path d="M21 13v2a3 3 0 0 1-3 3H3"/></svg>
                        <%= Fmt.integer(p.get("reposts")) %>
                    </span>
                    <span class="post-action">
                        <svg viewBox="0 0 24 24"><path d="M21 15a2 2 0 0 1-2 2H8l-5 4V5a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2z"/></svg>
                        <%= Fmt.integer(p.get("comments")) %>
                    </span>
                    <span class="post-action">
                        <svg viewBox="0 0 24 24"><path d="M20.8 4.6a5.5 5.5 0 0 0-7.8 0L12 5.7l-1.1-1.1a5.5 5.5 0 0 0-7.8 7.8l1.1 1.1L12 21l7.8-7.5 1.1-1.1a5.5 5.5 0 0 0-.1-7.8Z"/></svg>
                        <%= Fmt.integer(p.get("likes")) %>
                    </span>
                </div>
            </article>
            <%
                    }
                    if (!adPlaced) {
            %>
            <%= adHtml %>
            <%
                    }
                }
            %>
        </div>
    </section>

    <aside class="feed-right" id="trending">
        <div class="side-card">
            <div class="right-title"><span class="spark">✦</span> 闪光热搜</div>
            <div class="trend-list">
                <% int rank = 0; for (Map<String, Object> t : trends) { rank++;
                    String tag = t.get("tag") == null ? "" : String.valueOf(t.get("tag"));
                    long heat = Fmt.number(t.get("heat"));
                    long width = Math.max(8, Math.min(100, heat * 100 / maxHeat));
                %>
                <a class="trend-item" href="#feed">
                    <span class="trend-no"><%= String.format("%02d", rank) %></span>
                    <div class="trend-body">
                        <div class="trend-topic">
                            <span>#<%= Html.esc(t.get("topic")) %>#</span>
                            <% if (!tag.isEmpty()) { %><span class="trend-tag <%= ("沸".equals(tag) || "热".equals(tag)) ? "tag-hot" : "" %>"><%= Html.esc(tag) %></span><% } %>
                        </div>
                        <div class="trend-meta">热度 <%= Fmt.compact(heat) %> · <%= Html.esc(t.get("summary")) %></div>
                        <div class="heat-track"><i style="width:<%= width %>%"></i></div>
                    </div>
                </a>
                <% } %>
            </div>
        </div>

        <div class="right-note">
            <b>信息流里的「刚刚好」</b>
            <p>当你在星选商城浏览数码商品，闪光里的广告位就会优先出现数码相关的创意；如果你更关注美妆或咖啡，广告也会随之变化。广告平台只返回匹配的素材，闪光只提供广告位。</p>
            <% if (!platformBase.isEmpty()) { %>
            <a target="_blank" rel="noopener" href="<%= Html.attr(platformBase) %>/login?role=SLOT_PROVIDER">查看广告位与收入 ↗</a>
            <% } %>
        </div>
    </aside>
</main>
<jsp:include page="/WEB-INF/jsp/fragments/footer.jspf"/>
