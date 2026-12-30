<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="java.util.*, com.adcloud.platform.util.Html" %>
<%
    Map<String, Object> input = (Map<String, Object>) request.getAttribute("input");
    if (input == null) input = new LinkedHashMap<>();
    String formError = (String) request.getAttribute("formError");
    String ctx = request.getContextPath();
    request.setAttribute("pageTitle", "新建广告");
%>
<jsp:include page="/WEB-INF/jsp/fragments/head.jspf"/>
<div class="shell">
    <jsp:include page="/WEB-INF/jsp/fragments/advertiser-nav.jspf"/>
    <main class="main">
        <div class="page-head">
            <div>
                <div class="eyebrow"><a href="<%= ctx %>/advertiser/campaigns">我的广告</a> / 新建</div>
                <h1 class="page-title">在平台创建一条广告</h1>
                <p class="page-sub">除了电商网站提交的广告，你也可以直接在广告平台创建投放。创建后同样需要管理员审核，通过后再启动投放。</p>
            </div>
            <div class="head-actions"><a class="btn btn-ghost" href="<%= ctx %>/advertiser/campaigns">返回广告列表</a></div>
        </div>

        <% if (formError != null) { %><div class="form-error"><%= Html.esc(formError) %></div><% } %>

        <div class="two-col">
            <section class="card">
                <div class="card-head">
                    <div>
                        <h2 class="card-title">广告信息</h2>
                        <p class="card-sub">商品分类将作为精准匹配依据，请与电商站分类保持一致</p>
                    </div>
                </div>
                <div class="card-body">
                    <form method="post" action="<%= ctx %>/advertiser/campaign/new">
                        <div class="form-grid">
                            <div class="field">
                                <label>广告名称 <span class="req">*</span></label>
                                <input class="input" name="campaignName" maxlength="120" value="<%= Html.attr(input.get("campaignName")) %>" placeholder="例如 星野 X1 春季新品推广" required>
                            </div>
                            <div class="field">
                                <label>商品分类 <span class="req">*</span></label>
                                <input class="input" name="category" maxlength="50" list="categoryList" value="<%= Html.attr(input.get("category")) %>" placeholder="例如 数码" required>
                                <datalist id="categoryList">
                                    <option value="数码"></option>
                                    <option value="美妆"></option>
                                    <option value="食品"></option>
                                    <option value="运动"></option>
                                </datalist>
                                <span class="hint">与用户在电商站浏览的商品分类匹配。</span>
                            </div>
                            <div class="field">
                                <label>商品名称 <span class="req">*</span></label>
                                <input class="input" name="productName" maxlength="200" value="<%= Html.attr(input.get("productName")) %>" placeholder="例如 星野 X1 旗舰手机" required>
                            </div>
                            <div class="field">
                                <label>商品 ID（选填）</label>
                                <input class="input" name="productId" maxlength="64" value="<%= Html.attr(input.get("productId")) %>" placeholder="留空将自动生成">
                            </div>
                            <div class="field full">
                                <label>创意标题 <span class="req">*</span></label>
                                <input class="input" name="title" maxlength="120" value="<%= Html.attr(input.get("title")) %>" placeholder="例如 影像新标杆，记录每一刻" required>
                            </div>
                            <div class="field full">
                                <label>副标题 / 卖点</label>
                                <input class="input" name="subtitle" maxlength="255" value="<%= Html.attr(input.get("subtitle")) %>" placeholder="例如 蔡司联合影像 · 5000mAh 长续航">
                            </div>
                            <div class="field full">
                                <label>素材图片地址</label>
                                <input class="input" name="imageUrl" maxlength="500" value="<%= Html.attr(input.get("imageUrl")) %>" placeholder="/ecommerce/assets/img/products/phone.svg">
                                <span class="hint">支持 http(s) 图片地址，或以 / 开头的站内路径；留空时媒体广告位会以文字样式展示。</span>
                            </div>
                            <div class="field full">
                                <label>落地页地址 <span class="req">*</span></label>
                                <input class="input" name="landingUrl" maxlength="500" value="<%= Html.attr(input.get("landingUrl")) %>" placeholder="/ecommerce/product?id=1" required>
                                <span class="hint">用户点击广告后跳转的页面，通常为电商商品详情页。</span>
                            </div>
                            <div class="field">
                                <label>总预算（元） <span class="req">*</span></label>
                                <input class="input" name="budgetTotal" type="number" min="0.01" step="0.01" value="<%= Html.attr(input.get("budgetTotal")) %>" placeholder="例如 3000.00" required>
                            </div>
                            <div class="field">
                                <label>计费模式 <span class="req">*</span></label>
                                <select class="select" name="billingModel">
                                    <option value="CPM" <%= "CPM".equals(input.get("billingModel")) || input.get("billingModel") == null || String.valueOf(input.get("billingModel")).isEmpty() ? "selected" : "" %>>CPM · 按千次曝光计费</option>
                                    <option value="CPC" <%= "CPC".equals(input.get("billingModel")) ? "selected" : "" %>>CPC · 按点击计费</option>
                                </select>
                            </div>
                            <div class="field">
                                <label>出价（元） <span class="req">*</span></label>
                                <input class="input" name="bidAmount" type="number" min="0.0001" step="0.01" value="<%= Html.attr(input.get("bidAmount")) %>" placeholder="CPM 填 60 表示 60 元/千次曝光" required>
                                <span class="hint">CPM 为千次曝光出价，CPC 为单次点击出价。</span>
                            </div>
                        </div>
                        <div class="form-actions">
                            <button class="btn btn-primary" type="submit">创建并提交审核</button>
                            <a class="btn btn-ghost" href="<%= ctx %>/advertiser/campaigns">取消</a>
                        </div>
                    </form>
                </div>
            </section>

            <div class="stack">
                <section class="card">
                    <div class="card-head"><h2 class="card-title">投放流程</h2></div>
                    <div class="card-body">
                        <div class="list">
                            <div class="list-item"><span class="icon-box">1</span><div class="list-body"><span class="list-title">提交并进入平台审核</span><span class="list-sub">状态变为「待审核」，此时不会在媒体广告位展示。</span></div></div>
                            <div class="list-item"><span class="icon-box">2</span><div class="list-body"><span class="list-title">管理员审核素材</span><span class="list-sub">通过后状态为「待投放」；被驳回可修改素材后重提。</span></div></div>
                            <div class="list-item"><span class="icon-box">3</span><div class="list-body"><span class="list-title">你启动投放</span><span class="list-sub">在广告详情点击「启动投放」，广告才会进入媒体广告位。</span></div></div>
                            <div class="list-item"><span class="icon-box">4</span><div class="list-body"><span class="list-title">精准匹配与计费</span><span class="list-sub">媒体带访客标识请求时，平台按兴趣分类匹配并按曝光/点击计费。</span></div></div>
                        </div>
                    </div>
                </section>
                <section class="card">
                    <div class="card-head"><h2 class="card-title">素材参考</h2></div>
                    <div class="card-body">
                        <div class="alert-box blue">
                            站内示例素材：<br>
                            <span class="code">/ecommerce/assets/img/products/phone.svg</span><br>
                            <span class="code">/ecommerce/assets/img/products/skincare.svg</span><br>
                            <span class="code">/ecommerce/assets/img/products/coffee.svg</span>
                        </div>
                        <p class="hint" style="margin-top:12px">实际素材地址由电商网站提供。媒体广告位会按自身样式对素材进行裁剪展示。</p>
                    </div>
                </section>
            </div>
        </div>
    </main>
</div>
<jsp:include page="/WEB-INF/jsp/fragments/foot.jspf"/>
