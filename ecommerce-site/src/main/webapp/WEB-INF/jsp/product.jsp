<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="java.util.*, java.math.BigDecimal, java.math.RoundingMode, com.adcloud.common.util.Fmt, com.adcloud.common.util.Html" %>
<%
    Map<String, Object> product = (Map<String, Object>) request.getAttribute("product");
    List<Map<String, Object>> related = (List<Map<String, Object>>) request.getAttribute("related");
    Boolean reportSuccess = (Boolean) request.getAttribute("reportSuccess");
    String reportMessage = (String) request.getAttribute("reportMessage");
    String ctx = request.getContextPath();
    BigDecimal price = (BigDecimal) product.get("price");
    BigDecimal oldPrice = price.multiply(new BigDecimal("1.12")).setScale(0, RoundingMode.HALF_UP);
    String shopName = String.valueOf(product.get("shop_name"));
%>
<jsp:include page="/WEB-INF/jsp/fragments/head.jspf"/>
<jsp:include page="/WEB-INF/jsp/fragments/header.jspf"/>
<main class="page-main">
    <div class="wrap">
        <jsp:include page="/WEB-INF/jsp/fragments/flash.jspf"/>
        <nav class="breadcrumb" aria-label="面包屑">
            <a href="<%= ctx %>/">首页</a><span class="sep">/</span>
            <a href="<%= ctx %>/?category=<%= product.get("category_id") %>"><%= Html.esc(product.get("category_name")) %></a><span class="sep">/</span>
            <span><%= Html.esc(product.get("name")) %></span>
        </nav>

        <section class="product-detail">
            <div>
                <div class="detail-gallery">
                    <img src="<%= ctx %>/assets/img/products/<%= Html.attr(product.get("image_file")) %>" alt="<%= Html.attr(product.get("name")) %>">
                </div>
                <div class="detail-thumbs">
                    <div class="detail-thumb"><i></i> 正品保障</div>
                    <div class="detail-thumb"><i></i> 极速发货</div>
                    <div class="detail-thumb"><i></i> 7 天无忧退换</div>
                </div>
            </div>

            <div class="detail-info">
                <div class="detail-shop"><%= Html.esc(shopName) %> · <%= Html.esc(product.get("category_name")) %></div>
                <h1><%= Html.esc(product.get("name")) %></h1>
                <p class="detail-sub"><%= Html.esc(product.get("subtitle")) %></p>

                <div class="detail-price-row">
                    <span class="price"><small>¥</small><%= Fmt.money(price) %></span>
                    <span class="old-price">¥<%= Fmt.money(oldPrice) %></span>
                    <span class="stock">库存 <%= Fmt.integer(product.get("stock")) %> 件 · 已售 <%= Fmt.compact(product.get("sales")) %> 件</span>
                </div>

                <p class="detail-description"><%= Html.esc(product.get("description")) %></p>

                <div class="report-state <%= reportSuccess != null && reportSuccess ? "ok" : "fail" %>">
                    <span class="report-dot"></span>
                    <div>
                        <b><%= reportSuccess != null && reportSuccess ? "浏览行为已实时上报广告平台" : "浏览已记录，但广告平台暂未同步成功" %></b>
                        <span><%= Html.esc(reportMessage) %></span>
                        <span>当前访客标识：<span class="code"><%= Html.esc(request.getAttribute("visitorKey")) %></span></span>
                    </div>
                </div>

                <div class="detail-actions">
                    <a class="btn btn-primary btn-lg" href="<%= Html.attr(request.getAttribute("previewNews")) %>" target="_blank" rel="noopener">去媒体看我的专属广告 ↗</a>
                    <a class="btn btn-ghost" href="<%= ctx %>/footprints">查看浏览足迹</a>
                </div>

                <div class="shop-card">
                    <span class="shop-avatar"><%= Html.esc(shopName.substring(0, 1)) %></span>
                    <div>
                        <b><%= Html.esc(shopName) %></b>
                        <span><%= product.get("shop_description") == null ? "" : Html.esc(product.get("shop_description")) %></span>
                    </div>
                </div>
            </div>
        </section>

        <section class="precision-card">
            <div>
                <span class="eyebrow">Precision Loop · 精准闭环</span>
                <h3>同一个访客标识，打开三个媒体，看看广告是否「懂你」。</h3>
                <p>广告平台只会返回与你在商城浏览分类匹配、审核通过且正在投放的广告。广告上会标注兴趣匹配来源；在媒体上产生的曝光和点击会按 CPM / CPC 计入广告主预算与媒体结算。</p>
            </div>
            <div class="precision-links">
                <a class="preview-btn" target="_blank" rel="noopener" href="<%= Html.attr(request.getAttribute("previewNews")) %>">晨星新闻 · 顶部 / 侧边 <b>↗</b></a>
                <a class="preview-btn" target="_blank" rel="noopener" href="<%= Html.attr(request.getAttribute("previewFeed")) %>">闪光微博 · 信息流 <b>↗</b></a>
                <a class="preview-btn" target="_blank" rel="noopener" href="<%= Html.attr(request.getAttribute("previewVideo")) %>">映界视频 · 前贴片 <b>↗</b></a>
            </div>
        </section>

        <% if (related != null && !related.isEmpty()) { %>
        <div class="section-title">
            <div>
                <h2>同类好物推荐</h2>
                <p>和「<%= Html.esc(product.get("category_name")) %>」相关的更多选择</p>
            </div>
            <a class="more" href="<%= ctx %>/?category=<%= product.get("category_id") %>">查看全部 →</a>
        </div>
        <div class="product-grid">
            <% for (Map<String, Object> p : related) { %>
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
    </div>
</main>
<jsp:include page="/WEB-INF/jsp/fragments/footer.jspf"/>
