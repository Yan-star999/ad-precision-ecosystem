<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="java.util.*, java.net.URLEncoder, java.nio.charset.StandardCharsets, com.adcloud.common.util.Fmt, com.adcloud.common.util.Html" %>
<%
    List<Map<String, Object>> categories = (List<Map<String, Object>>) request.getAttribute("categories");
    List<Map<String, Object>> products = (List<Map<String, Object>>) request.getAttribute("products");
    long selectedCategory = request.getAttribute("selectedCategory") == null ? 0L : ((Number) request.getAttribute("selectedCategory")).longValue();
    String keyword = (String) request.getAttribute("keyword");
    String ctx = request.getContextPath();
    String keywordEncoded = URLEncoder.encode(keyword == null ? "" : keyword, StandardCharsets.UTF_8);
%>
<jsp:include page="/WEB-INF/jsp/fragments/head.jspf"/>
<jsp:include page="/WEB-INF/jsp/fragments/header.jspf"/>
<main class="page-main">
    <div class="wrap">
        <jsp:include page="/WEB-INF/jsp/fragments/flash.jspf"/>

        <% if ((keyword == null || keyword.isEmpty()) && selectedCategory == 0) { %>
        <section class="mall-hero">
            <div class="hero-copy">
                <span class="eyebrow">StarMall · Curated Lifestyle</span>
                <h1>认真挑好物，<br>让生活<em>刚刚好</em>。</h1>
                <p>从影像旗舰到一杯冷萃，从换季修护到轻跃开跑。每一次浏览都在帮你更了解自己，也让下一个打开的媒体网站，更懂你此刻的兴趣。</p>
                <div class="hero-actions">
                    <a class="btn btn-primary btn-lg" href="#products">开始逛逛</a>
                    <a class="btn btn-ghost btn-lg" href="<%= ctx %>/footprints">查看我的足迹</a>
                </div>
                <div class="hero-note-row">
                    <span>浏览行为实时上报广告平台</span>
                    <span>媒体带访客标识请求精准广告</span>
                    <span>全流程真实数据落库</span>
                </div>
            </div>
            <div class="hero-stage" aria-hidden="true">
                <div class="hero-tile t1"><img src="<%= ctx %>/assets/img/products/phone.svg" alt=""></div>
                <div class="hero-tile t2"><img src="<%= ctx %>/assets/img/products/headphones.svg" alt=""></div>
                <div class="hero-tile t3"><img src="<%= ctx %>/assets/img/products/skincare.svg" alt=""></div>
                <div class="hero-float"><b>正在浏览 · 星野 X1</b>数码兴趣权重 +1</div>
            </div>
        </section>
        <% } %>

        <div class="category-strip" id="products" style="margin-top:<%= ((keyword == null || keyword.isEmpty()) && selectedCategory == 0) ? "26px" : "0" %>">
            <a class="category-chip <%= selectedCategory == 0 ? "active" : "" %>" href="<%= ctx %>/<%= keyword == null || keyword.isEmpty() ? "" : "?q=" + keywordEncoded %>">全部好物</a>
            <% for (Map<String, Object> c : categories) { %>
            <a class="category-chip <%= selectedCategory == ((Number) c.get("id")).longValue() ? "active" : "" %>"
               href="<%= ctx %>/?category=<%= c.get("id") %><%= keyword == null || keyword.isEmpty() ? "" : "&q=" + keywordEncoded %>"><%= Html.esc(c.get("name")) %></a>
            <% } %>
            <% if (keyword != null && !keyword.isEmpty()) { %>
            <a class="category-chip" href="<%= ctx %>/<%= selectedCategory > 0 ? "?category=" + selectedCategory : "" %>">清除搜索「<%= Html.esc(keyword) %>」</a>
            <% } %>
        </div>

        <div class="section-title">
            <div>
                <h2><%= selectedCategory > 0 ? "分类精选" : (keyword != null && !keyword.isEmpty() ? "搜索结果" : "本周人气好物") %></h2>
                <p>
                    <%= keyword != null && !keyword.isEmpty() ? "关键词「" + Html.esc(keyword) + "」 · " : "" %>
                    共 <b><%= products == null ? 0 : products.size() %></b> 件商品
                </p>
            </div>
            <% if (selectedCategory == 0 && (keyword == null || keyword.isEmpty())) { %><span class="muted tiny">按销量与口碑排序</span><% } %>
        </div>

        <% if (products == null || products.isEmpty()) { %>
        <div class="card card-pad">
            <div class="empty">
                <b>没有找到相关商品</b>
                换一个关键词或分类看看，或者直接返回商城首页。
                <div style="margin-top:14px"><a class="btn btn-primary" href="<%= ctx %>/">回首页看看</a></div>
            </div>
        </div>
        <% } else { %>
        <div class="product-grid">
            <% for (Map<String, Object> p : products) { %>
            <a class="product-card" href="<%= ctx %>/product?id=<%= p.get("id") %>">
                <div class="product-media">
                    <img src="<%= ctx %>/assets/img/products/<%= Html.attr(p.get("image_file")) %>" alt="<%= Html.attr(p.get("name")) %>">
                    <span class="tag"><%= Html.esc(p.get("category_name")) %></span>
                </div>
                <div class="product-body">
                    <span class="product-shop"><%= Html.esc(p.get("shop_name")) %></span>
                    <span class="product-name"><%= Html.esc(p.get("name")) %></span>
                    <span class="product-sub"><%= Html.esc(p.get("subtitle")) %></span>
                    <div class="product-foot">
                        <span class="price"><small>¥</small><%= Fmt.money(p.get("price")) %></span>
                        <span class="sales">已售 <%= Fmt.compact(p.get("sales")) %> 件</span>
                    </div>
                </div>
            </a>
            <% } %>
        </div>
        <% } %>

        <section class="precision-card">
            <div>
                <span class="eyebrow">Interest → Ad · 精准投放闭环</span>
                <h3>你刚才看了什么，媒体就推什么。</h3>
                <p>当前访客标识 <span class="code"><%= Html.esc(request.getAttribute("visitorKey")) %></span> 的浏览行为已经被广告平台记录。点击右侧，带着同一个标识打开媒体站点，看看广告平台为你召回的广告是否与你的兴趣一致。</p>
            </div>
            <div class="precision-links">
                <a class="preview-btn" target="_blank" rel="noopener" href="<%= Html.attr(request.getAttribute("previewNews")) %>">晨星新闻 <b>↗</b></a>
                <a class="preview-btn" target="_blank" rel="noopener" href="<%= Html.attr(request.getAttribute("previewFeed")) %>">闪光微博 <b>↗</b></a>
                <a class="preview-btn" target="_blank" rel="noopener" href="<%= Html.attr(request.getAttribute("previewVideo")) %>">映界视频 <b>↗</b></a>
            </div>
        </section>
    </div>
</main>
<jsp:include page="/WEB-INF/jsp/fragments/footer.jspf"/>
