<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="java.util.*, com.adcloud.common.util.Fmt, com.adcloud.common.util.Html, com.adcloud.common.media.AdResult, com.adcloud.news.web.AdRenderer" %>
<%
    Map<String, Object> featured = (Map<String, Object>) request.getAttribute("featured");
    List<Map<String, Object>> articles = (List<Map<String, Object>>) request.getAttribute("articles");
    List<Map<String, Object>> hot = (List<Map<String, Object>>) request.getAttribute("hot");
    AdResult topAd = (AdResult) request.getAttribute("topAd");
    AdResult sideAd = (AdResult) request.getAttribute("sideAd");
    String ctx = request.getContextPath();
    String currentCategory = request.getAttribute("currentCategory") == null ? "" : String.valueOf(request.getAttribute("currentCategory"));
    String platformBase = request.getAttribute("platformBase") == null ? "" : String.valueOf(request.getAttribute("platformBase"));
    String endOfList = "END";
%>
<jsp:include page="/WEB-INF/jsp/fragments/head.jspf"/>
<jsp:include page="/WEB-INF/jsp/fragments/masthead.jspf"/>
<main class="news-main">
    <div class="news-wrap">
        <%= AdRenderer.topBanner(topAd, ctx) %>

        <% if (featured == null) { %>
        <div class="news-empty">
            <b>这个栏目暂时还没有文章</b>
            可以换一个分类，或者返回首页阅读全部报道。
            <div style="margin-top:14px"><a class="news-header-link" href="<%= ctx %>/">返回首页</a></div>
        </div>
        <% } %>

        <div class="news-hero-grid">
            <div>
                <% if (featured != null) {
                    String coverKey = String.valueOf(featured.get("cover_key"));
                    String fCategory = String.valueOf(featured.get("category"));
                %>
                <article class="feature-story">
                    <a class="feature-link" href="<%= ctx %>/article?id=<%= featured.get("id") %>">
                        <div class="story-cover cover-<%= Html.attr(coverKey) %>">
                            <span class="cover-tag"><%= Html.esc(fCategory) %> · 头条</span>
                            <span class="cover-ghost"><%= Html.esc(fCategory.substring(0, 1)) %></span>
                        </div>
                        <div class="feature-body">
                            <span class="story-kicker">封面报道</span>
                            <h1><%= Html.esc(featured.get("title")) %></h1>
                            <p><%= Html.esc(featured.get("summary")) %></p>
                            <div class="story-meta">
                                <b><%= Html.esc(featured.get("author")) %></b>
                                <span class="sep">/</span>
                                <span><%= Fmt.ago(featured.get("published_at")) %></span>
                                <span class="sep">/</span>
                                <span><%= Fmt.compact(featured.get("views")) %> 阅读</span>
                            </div>
                        </div>
                    </a>
                </article>
                <% } %>

                <div class="section-head">
                    <h2><%= currentCategory.isEmpty() ? "最新报道" : currentCategory + " · 最新报道" %></h2>
                    <span><%= (articles == null ? 0 : articles.size()) + (featured == null ? 0 : 1) %> 篇文章</span>
                </div>

                <% if (articles == null || articles.isEmpty() && featured == null) { %>
                <div class="news-empty"><b>暂无文章</b>换一个分类继续阅读。</div>
                <% } else { %>
                <div class="news-list">
                    <% for (Map<String, Object> a : articles) {
                        String coverKey = String.valueOf(a.get("cover_key"));
                    %>
                    <article class="story-row">
                        <a class="story-thumb" href="<%= ctx %>/article?id=<%= a.get("id") %>" aria-label="<%= Html.attr(a.get("title")) %>">
                            <div class="mini-cover cover-<%= Html.attr(coverKey) %>">
                                <span class="cover-tag"><%= Html.esc(a.get("category")) %></span>
                            </div>
                        </a>
                        <div class="story-row-body">
                            <span class="story-row-cat"><%= Html.esc(a.get("category")) %> · <%= Html.esc(a.get("author")) %></span>
                            <a class="story-row-title" href="<%= ctx %>/article?id=<%= a.get("id") %>"><%= Html.esc(a.get("title")) %></a>
                            <span class="story-row-summary"><%= Html.esc(a.get("summary")) %></span>
                            <div class="story-meta">
                                <span><%= Fmt.ago(a.get("published_at")) %></span>
                                <span class="sep">/</span>
                                <span><%= Fmt.compact(a.get("views")) %> 阅读</span>
                            </div>
                        </div>
                    </article>
                    <% } %>
                </div>
                <% } %>
            </div>

            <aside class="news-side">
                <%= AdRenderer.sidebar(sideAd, ctx) %>

                <section class="side-panel">
                    <h2 class="side-title">热门阅读</h2>
                    <p class="side-title-sub">过去一周读者最关注的报道</p>
                    <div class="hot-list">
                        <% int hotIndex = 0; for (Map<String, Object> h : hot) { hotIndex++; %>
                        <a class="hot-item" href="<%= ctx %>/article?id=<%= h.get("id") %>">
                            <span class="hot-no"><%= String.format("%02d", hotIndex) %></span>
                            <div class="hot-item-body">
                                <b><%= Html.esc(h.get("title")) %></b>
                                <span><%= Html.esc(h.get("category")) %> · <%= Fmt.compact(h.get("views")) %> 阅读</span>
                            </div>
                        </a>
                        <% } %>
                    </div>
                </section>

                <section class="side-note">
                    <b>为什么这里的广告不一样？</b>
                    <p>晨星新闻只负责提供广告位，不保存你的电商浏览数据。广告平台会根据你携带的访客标识，匹配你在星选商城浏览过的商品分类，再返回对应的创意。</p>
                    <% if (!platformBase.isEmpty()) { %>
                    <a target="_blank" rel="noopener" href="<%= Html.attr(platformBase) %>/login?role=SLOT_PROVIDER">媒体合作方后台 · 查看广告位与结算 ↗</a>
                    <% } %>
                </section>
            </aside>
        </div>
    </div>
</main>
<jsp:include page="/WEB-INF/jsp/fragments/footer.jspf"/>
