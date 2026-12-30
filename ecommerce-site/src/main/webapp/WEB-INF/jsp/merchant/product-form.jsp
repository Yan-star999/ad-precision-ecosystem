<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="java.util.*, com.adcloud.common.util.Html" %>
<%
    Map<String, Object> product = (Map<String, Object>) request.getAttribute("product");
    boolean isNew = product == null || product.get("id") == null || ((Number) product.get("id")).longValue() == 0;
    if (product == null) product = new LinkedHashMap<>();
    List<Map<String, Object>> categories = (List<Map<String, Object>>) request.getAttribute("categories");
    List<String> images = (List<String>) request.getAttribute("images");
    String formError = (String) request.getAttribute("formError");
    String status = String.valueOf(product.get("status") == null ? "ACTIVE" : product.get("status"));
    String imageFile = String.valueOf(product.get("image_file") == null ? images.get(0) : product.get("image_file"));
    String ctx = request.getContextPath();
    request.setAttribute("merchantNav", "products");
    request.setAttribute("pageTitle", isNew ? "新增商品" : "编辑商品");
%>
<jsp:include page="/WEB-INF/jsp/fragments/head.jspf"/>
<jsp:include page="/WEB-INF/jsp/fragments/merchant-head.jspf"/>
<main class="merchant-main">
    <div class="wrap">
        <div class="merchant-hero">
            <div>
                <span class="eyebrow"><a href="<%= ctx %>/merchant">商家中心</a> / 商品管理</span>
                <h1><%= isNew ? "新增一件商品" : "编辑商品" %></h1>
                <p><%= isNew ? "填写商品信息后，商品会出现在星选商城，并可被用于创建广告。" : "更新商品信息、价格、库存与上下架状态。" %></p>
            </div>
            <div class="head-actions"><a class="btn btn-ghost" href="<%= ctx %>/merchant">返回商家中心</a></div>
        </div>

        <% if (formError != null) { %><div class="form-error"><%= Html.esc(formError) %></div><% } %>

        <div class="two-col wide-left">
            <section class="card">
                <div class="card-head">
                    <h2 class="card-title">商品信息</h2>
                    <span class="status <%= "ACTIVE".equals(status) ? "s-active" : "s-paused" %>"><%= "ACTIVE".equals(status) ? "在售" : "已下架" %></span>
                </div>
                <div class="card-body">
                    <form method="post" action="<%= ctx %>/merchant/product">
                        <input type="hidden" name="id" value="<%= product.get("id") == null ? 0 : product.get("id") %>">
                        <div class="form-grid">
                            <div class="field full">
                                <label>商品名称 <span class="req">*</span></label>
                                <input class="input" name="name" maxlength="120" value="<%= Html.attr(product.get("name")) %>" placeholder="例如 星野 X1 旗舰手机" required>
                            </div>
                            <div class="field full">
                                <label>商品卖点</label>
                                <input class="input" name="subtitle" maxlength="200" value="<%= Html.attr(product.get("subtitle")) %>" placeholder="一句话概括商品特点，会展示在商品卡片上">
                            </div>
                            <div class="field">
                                <label>商品分类 <span class="req">*</span></label>
                                <select class="select" name="categoryId" required>
                                    <option value="">请选择分类</option>
                                    <% for (Map<String, Object> c : categories) {
                                        boolean selected = product.get("category_id") != null && String.valueOf(product.get("category_id")).equals(String.valueOf(c.get("id")));
                                    %>
                                    <option value="<%= c.get("id") %>" <%= selected ? "selected" : "" %>><%= Html.esc(c.get("name")) %></option>
                                    <% } %>
                                </select>
                                <span class="hint">用户浏览该分类商品后，广告平台会提升该分类兴趣权重。</span>
                            </div>
                            <div class="field">
                                <label>商品图片示意 <span class="req">*</span></label>
                                <select class="select" name="imageFile" id="imageSelect">
                                    <% for (String img : images) { %>
                                    <option value="<%= img %>" <%= img.equals(imageFile) ? "selected" : "" %>><%= img.replace(".svg", "") %></option>
                                    <% } %>
                                </select>
                                <span class="hint">演示项目使用内置 SVG 商品插画，不需要上传文件。</span>
                            </div>
                            <div class="field">
                                <label>售价（元） <span class="req">*</span></label>
                                <input class="input" name="price" type="number" min="0.01" step="0.01" value="<%= Html.attr(product.get("price")) %>" required>
                            </div>
                            <div class="field">
                                <label>库存 <span class="req">*</span></label>
                                <input class="input" name="stock" type="number" min="0" step="1" value="<%= Html.attr(product.get("stock") == null ? 0 : product.get("stock")) %>" required>
                            </div>
                            <div class="field">
                                <label>销售状态</label>
                                <select class="select" name="status">
                                    <option value="ACTIVE" <%= "ACTIVE".equals(status) ? "selected" : "" %>>在售（商城可见）</option>
                                    <option value="OFFLINE" <%= "OFFLINE".equals(status) ? "selected" : "" %>>下架（商城不可见）</option>
                                </select>
                            </div>
                            <div class="field full">
                                <label>商品描述</label>
                                <textarea class="textarea" name="description" maxlength="2000" placeholder="补充商品材质、规格、适用场景等详细信息。"><%= Html.esc(product.get("description")) %></textarea>
                            </div>
                        </div>
                        <div class="form-actions">
                            <button class="btn btn-primary" type="submit"><%= isNew ? "创建商品" : "保存修改" %></button>
                            <a class="btn btn-ghost" href="<%= ctx %>/merchant">取消</a>
                        </div>
                    </form>
                </div>
            </section>

            <aside class="stack sticky-side">
                <section class="card">
                    <div class="card-head"><h2 class="card-title">图片预览</h2></div>
                    <div class="card-body">
                        <div class="detail-gallery" style="border-radius:18px">
                            <img id="imagePreview" src="<%= ctx %>/assets/img/products/<%= Html.attr(imageFile) %>" alt="商品图片预览" style="aspect-ratio:4/3;object-fit:cover;width:100%">
                        </div>
                        <p class="hint" style="margin-top:10px">预览会随左侧选择的图片示意更新。</p>
                    </div>
                </section>
                <section class="card">
                    <div class="card-head"><h2 class="card-title">提示</h2></div>
                    <div class="card-body">
                        <div class="alert alert-info">商品名称、卖点和分类会一起出现在广告创意中；在电商网站创建广告时，系统会自动带上商品图片与商品详情页作为落地页。</div>
                    </div>
                </section>
            </aside>
        </div>
    </div>
</main>
<script>
    (function () {
        var select = document.getElementById('imageSelect');
        var preview = document.getElementById('imagePreview');
        if (select && preview) {
            select.addEventListener('change', function () {
                preview.src = '<%= ctx %>/assets/img/products/' + select.value;
            });
        }
    })();
</script>
<jsp:include page="/WEB-INF/jsp/fragments/footer.jspf"/>
