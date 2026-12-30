<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="java.util.*, com.adcloud.common.util.Fmt, com.adcloud.common.util.Html" %>
<%
    List<Map<String, Object>> submissions = (List<Map<String, Object>>) request.getAttribute("submissions");
    List<Map<String, Object>> products = (List<Map<String, Object>>) request.getAttribute("products");
    Map<String, Object> formInput = (Map<String, Object>) request.getAttribute("formInput");
    if (formInput == null) formInput = new LinkedHashMap<>();
    String formError = (String) request.getAttribute("formError");
    String syncMessage = (String) request.getAttribute("syncMessage");
    Boolean syncFailed = (Boolean) request.getAttribute("syncFailed");
    String platformBase = request.getAttribute("platformBase") == null ? "" : String.valueOf(request.getAttribute("platformBase"));
    String ctx = request.getContextPath();
    request.setAttribute("merchantNav", "ads");
    request.setAttribute("pageTitle", "广告投放");
%>
<jsp:include page="/WEB-INF/jsp/fragments/head.jspf"/>
<jsp:include page="/WEB-INF/jsp/fragments/merchant-head.jspf"/>
<main class="merchant-main">
    <div class="wrap">
        <jsp:include page="/WEB-INF/jsp/fragments/flash.jspf"/>
        <div class="merchant-hero">
            <div>
                <span class="eyebrow">Ad Submission</span>
                <h1>广告投放</h1>
                <p>选择商品、填写创意素材与预算，提交广告平台审核。审核通过并启动后，广告才会在媒体网站根据用户兴趣展示。</p>
            </div>
            <div class="head-actions">
                <% if (!platformBase.isEmpty()) { %>
                <a class="btn btn-ghost" target="_blank" rel="noopener" href="<%= Html.attr(platformBase) %>/login?role=ADVERTISER">进入广告平台投放商工作台 ↗</a>
                <% } %>
            </div>
        </div>

        <% if (syncMessage != null) { %>
        <div class="alert <%= Boolean.TRUE.equals(syncFailed) ? "alert-warn" : "alert-info" %>" style="margin-bottom:18px">
            <%= Html.esc(syncMessage) %>
        </div>
        <% } %>

        <div class="two-col ads-layout">
            <section class="card" id="new-ad">
                <div class="card-head">
                    <div>
                        <h2 class="card-title">新建广告并提交平台审核</h2>
                        <p class="card-sub">提交时电商站通过签名 API 把创意与预算写入广告平台，平台生成广告并进入待审核状态</p>
                    </div>
                    <span class="tag tag-brand">电商会员提交</span>
                </div>
                <div class="card-body">
                    <% if (formError != null) { %><div class="form-error"><%= Html.esc(formError) %></div><% } %>
                    <% if (products == null || products.isEmpty()) { %>
                    <div class="empty">
                        <b>没有可用于投放的在售商品</b>
                        请先在商家中心创建或上架一件商品，再回来提交广告。
                        <div style="margin-top:14px"><a class="btn btn-primary" href="<%= ctx %>/merchant/product">＋ 新增商品</a></div>
                    </div>
                    <% } else { %>
                    <form method="post" action="<%= ctx %>/merchant/ads/submit">
                        <div class="form-grid">
                            <div class="field full">
                                <label>选择在售商品 <span class="req">*</span></label>
                                <select class="select" name="productId" id="productSelect" required>
                                    <% for (Map<String, Object> p : products) {
                                        boolean selected = formInput.get("productId") != null && String.valueOf(formInput.get("productId")).equals(String.valueOf(p.get("id")));
                                    %>
                                    <option value="<%= p.get("id") %>" data-name="<%= Html.attr(p.get("name")) %>" data-subtitle="<%= Html.attr(p.get("subtitle")) %>"
                                            <%= selected ? "selected" : "" %>><%= Html.esc(p.get("name")) %> · ¥<%= Fmt.money(p.get("price")) %> · <%= Html.esc(p.get("category_name")) %></option>
                                    <% } %>
                                </select>
                                <span class="hint">广告落地页会自动指向该商品的详情页，商品分类将用于与用户兴趣匹配。</span>
                            </div>
                            <div class="field full">
                                <label>广告名称 <span class="req">*</span></label>
                                <input class="input" name="campaignName" maxlength="120" value="<%= Html.attr(formInput.get("campaignName")) %>" placeholder="例如 星野 X1 影像旗舰上市" required>
                            </div>
                            <div class="field">
                                <label>创意标题 <span class="req">*</span></label>
                                <input class="input" name="creativeTitle" id="creativeTitle" maxlength="120" value="<%= Html.attr(formInput.get("creativeTitle")) %>" placeholder="会作为广告主标题展示" required>
                            </div>
                            <div class="field">
                                <label>创意副标题</label>
                                <input class="input" name="creativeSubtitle" id="creativeSubtitle" maxlength="255" value="<%= Html.attr(formInput.get("creativeSubtitle")) %>" placeholder="补充卖点，会展示在标题下方">
                            </div>
                            <div class="field">
                                <label>总预算（元） <span class="req">*</span></label>
                                <input class="input" name="budgetTotal" type="number" min="0.01" step="0.01" value="<%= Html.attr(formInput.get("budgetTotal")) %>" placeholder="例如 3000.00" required>
                                <span class="hint">预算消耗完毕后广告自动停止投放。</span>
                            </div>
                            <div class="field">
                                <label>计费模式 <span class="req">*</span></label>
                                <select class="select" name="billingModel">
                                    <option value="CPM" <%= !"CPC".equals(formInput.get("billingModel")) ? "selected" : "" %>>CPM · 按千次曝光计费</option>
                                    <option value="CPC" <%= "CPC".equals(formInput.get("billingModel")) ? "selected" : "" %>>CPC · 按点击计费</option>
                                </select>
                            </div>
                            <div class="field">
                                <label>出价（元） <span class="req">*</span></label>
                                <input class="input" name="bidAmount" type="number" min="0.0001" step="0.01" value="<%= Html.attr(formInput.get("bidAmount")) %>" placeholder="CPM 填 60 表示 60 元/千次曝光" required>
                                <span class="hint">平台会按各媒体回传的曝光/点击扣减预算。</span>
                            </div>
                        </div>
                        <div class="submit-note">
                            <b>提交链路：</b>商城 × 广告平台（EC_STARMALL 会员签名）→ <span class="code">POST /api/v1/campaigns/submit</span> → 平台创建广告并进入「待审核」→ 管理员审核通过后，你需要登录广告平台，以商家对应的广告投放商账号启动投放。
                        </div>
                        <div class="form-actions">
                            <button class="btn btn-primary" type="submit">提交平台审核</button>
                            <a class="btn btn-ghost" href="<%= ctx %>/merchant">返回商家中心</a>
                        </div>
                    </form>
                    <% } %>
                </div>
            </section>

            <aside class="stack">
                <section class="card">
                    <div class="card-head">
                        <div>
                            <h2 class="card-title">我的广告提交记录</h2>
                            <p class="card-sub">由商城本地库保存，并通过平台接口同步状态</p>
                        </div>
                    </div>
                    <div class="card-body">
                        <% if (submissions == null || submissions.isEmpty()) { %>
                        <div class="empty"><b>还没有提交记录</b>填写左侧表单，提交第一条广告。</div>
                        <% } else { %>
                        <div class="ad-list">
                            <% for (Map<String, Object> a : submissions) {
                                String status = String.valueOf(a.get("status"));
                                String label = switch (status) {
                                    case "PENDING" -> "待审核";
                                    case "APPROVED" -> "待投放";
                                    case "ACTIVE" -> "投放中";
                                    case "PAUSED" -> "已暂停";
                                    case "REJECTED" -> "已驳回";
                                    case "COMPLETED" -> "已完成";
                                    default -> status;
                                };
                                String badge = switch (status) {
                                    case "PENDING" -> "s-pending";
                                    case "APPROVED" -> "s-approved";
                                    case "ACTIVE" -> "s-active";
                                    case "PAUSED" -> "s-paused";
                                    case "REJECTED" -> "s-rejected";
                                    case "COMPLETED" -> "s-completed";
                                    default -> "s-paused";
                                };
                            %>
                            <div class="ad-item">
                                <div class="ad-item-thumb">
                                    <% if (a.get("image_file") != null) { %><img src="<%= ctx %>/assets/img/products/<%= Html.attr(a.get("image_file")) %>" alt=""><% } %>
                                </div>
                                <div class="ad-item-body">
                                    <span class="ad-item-title"><%= Html.esc(a.get("creative_title")) %></span>
                                    <span class="ad-item-sub"><%= Html.esc(a.get("campaign_name")) %> · 平台 #<%= a.get("platform_campaign_id") %></span>
                                    <span class="ad-item-sub">¥<%= Fmt.money(a.get("budget_total")) %> · <%= Html.esc(a.get("billing_model")) %> ¥<%= Fmt.money(a.get("bid_amount")) %> · <%= Fmt.shortDate(a.get("updated_at")) %></span>
                                    <% if ("APPROVED".equals(status)) { %>
                                    <span class="ad-item-sub" style="color:#2b6098">已通过审核，请到广告平台启动投放</span>
                                    <% } %>
                                    <% if (a.get("audit_remark") != null && !String.valueOf(a.get("audit_remark")).isEmpty()) { %>
                                    <span class="ad-item-sub" style="color:#a53023">审核意见：<%= Html.esc(a.get("audit_remark")) %></span>
                                    <% } %>
                                </div>
                                <div class="ad-item-side"><span class="status <%= badge %>"><%= label %></span></div>
                            </div>
                            <% } %>
                        </div>
                        <% } %>
                    </div>
                    <div class="card-foot">状态刷新失败时会保留最近一次同步结果，并给出提示。</div>
                </section>

                <% if (!platformBase.isEmpty()) { %>
                <section class="card">
                    <div class="card-head"><h2 class="card-title">下一步：启动投放</h2></div>
                    <div class="card-body">
                        <p class="tiny muted" style="line-height:1.8">商家账号在广告平台上对应广告投放商账号，用户名与密码和商家中心一致。审核通过后登录广告平台，在「我的广告」中找到对应广告并点击「启动投放」，也可以追加预算或修改被驳回的素材。</p>
                        <div class="form-actions">
                            <a class="btn btn-dark btn-block" target="_blank" rel="noopener" href="<%= Html.attr(platformBase) %>/login?role=ADVERTISER">打开广告平台投放商入口 ↗</a>
                        </div>
                    </div>
                </section>
                <% } %>
            </aside>
        </div>
    </div>
</main>
<script>
    (function () {
        var select = document.getElementById('productSelect');
        var title = document.getElementById('creativeTitle');
        var subtitle = document.getElementById('creativeSubtitle');
        if (!select) return;
        select.addEventListener('change', function () {
            var opt = select.options[select.selectedIndex];
            if (!opt) return;
            if (title && !title.value.trim()) title.value = opt.getAttribute('data-name') || '';
            if (subtitle && !subtitle.value.trim()) subtitle.value = opt.getAttribute('data-subtitle') || '';
        });
    })();
</script>
<jsp:include page="/WEB-INF/jsp/fragments/footer.jspf"/>
