<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="java.util.*, com.adcloud.common.util.Fmt, com.adcloud.common.util.Html, com.adcloud.common.media.AdResult, com.adcloud.news.web.AdRenderer" %>
<%
    Map<String, Object> article = (Map<String, Object>) request.getAttribute("article");
    List<Map<String, Object>> related = (List<Map<String, Object>>) request.getAttribute("related");
    List<Map<String, Object>> hot = (List<Map<String, Object>>) request.getAttribute("hot");
    AdResult topAd = (AdResult) request.getAttribute("topAd");
    AdResult sideAd = (AdResult) request.getAttribute("sideAd");
    String ctx = request.getContextPath();
    String platformBase = request.getAttribute("platformBase") == null ? "" : String.valueOf(request.getAttribute("platformBase"));
    String coverKey = String.valueOf(article.get("cover_key"));
    String category = String.valueOf(article.get("category"));
    String content = String.valueOf(article.get("content"));
    String[] paragraphs = content.split("\\n\\s*\\n");
%>
<jsp:include page="/WEB-INF/jsp/fragments/head.jspf"/>
<jsp:include page="/WEB-INF/jsp/fragments/masthead.jspf"/>
<main class="news-main">
    <div class="news-wrap">
        <%= AdRenderer.topBanner(topAd, ctx) %>

        <div class="article-layout">
            <article class="article">
                <div class="article-breadcrumb">
                    <a href="<%= ctx %>/">首页</a><span class="sep">/</span>
                    <a href="<%= ctx %>/?category=<%= java.net.URLEncoder.encode(category, java.nio.charset.StandardCharsets.UTF_8) %>"><%= Html.esc(category) %></a><span class="sep">/</span>
                    <span>正文</span>
                </div>
                <span class="story-kicker"><%= Html.esc(category) %></span>
                <h1><%= Html.esc(article.get("title")) %></h1>
                <p class="article-lead"><%= Html.esc(article.get("summary")) %></p>
                <div class="article-meta">
                    <span>作者 <b><%= Html.esc(article.get("author")) %></b></span>
                    <span class="sep">/</span>
                    <span><%= Fmt.dateTime(article.get("published_at")) %></span>
                    <span class="sep">/</span>
                    <span><%= Fmt.compact(article.get("views")) %> 阅读</span>
                </div>

                <div class="article-cover">
                    <div class="story-cover cover-<%= Html.attr(coverKey) %>">
                        <span class="cover-tag"><%= Html.esc(category) %></span>
                        <span class="cover-ghost"><%= Html.esc(category.substring(0, 1)) %></span>
                    </div>
                </div>

                <div class="article-content">
                    <% for (String paragraph : paragraphs) { %>
                    <p><%= Html.esc(paragraph.trim()) %></p>
                    <% } %>
                </div>

                <div class="article-tags">
                    <span class="article-tag"># <%= Html.esc(category) %></span>
                    <span class="article-tag"># 晨星新闻</span>
                    <span class="article-tag"># 深度阅读</span>
                </div>

                <% if (related != null && !related.isEmpty()) { %>
                <h2 class="related-title">延伸阅读</h2>
                <div class="article-related">
                    <% for (Map<String, Object> r : related) { %>
                    <a class="related-item" href="<%= ctx %>/article?id=<%= r.get("id") %>">
                        <div class="related-thumb">
                            <div class="mini-cover cover-<%= Html.attr(r.get("cover_key")) %>"></div>
                        </div>
                        <div class="related-body">
                            <b><%= Html.esc(r.get("title")) %></b>
                            <span><%= Html.esc(r.get("category")) %> · <%= Fmt.ago(r.get("published_at")) %></span>
                        </div>
                    </a>
                    <% } %>
                </div>
                <% } %>
            </article>

            <aside class="news-side">
                <%= AdRenderer.sidebar(sideAd, ctx) %>

                <section class="side-panel">
                    <h2 class="side-title">热门阅读</h2>
                    <p class="side-title-sub">正在被阅读的报道</p>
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
                    <b>广告与内容分开运营</b>
                    <p>广告位的素材由广告平台提供，晨星新闻仅上报曝光与点击，不直接访问电商或广告平台数据库。返回首页可继续浏览其他报道。</p>
                    <% if (!platformBase.isEmpty()) { %>
                    <a target="_blank" rel="noopener" href="<%= Html.attr(platformBase) %>/login?role=SLOT_PROVIDER">媒体合作方后台 ↗</a>
                    <% } %>
                </section>
            </aside>
        </div>
    </div>
</main>
<jsp:include page="/WEB-INF/jsp/fragments/footer.jspf"/>
