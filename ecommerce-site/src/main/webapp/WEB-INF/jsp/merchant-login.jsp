<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="com.adcloud.common.util.Html" %>
<%
    String error = (String) request.getAttribute("loginError");
    String username = (String) request.getAttribute("username");
    String next = (String) request.getAttribute("next");
    String ctx = request.getContextPath();
%>
<jsp:include page="/WEB-INF/jsp/fragments/head.jspf"/>
<main class="auth-page">
    <div class="wrap">
        <div class="auth-panel">
            <section class="auth-art" style="background:radial-gradient(circle at 80% 15%, rgba(255,190,124,.4), transparent 35%), linear-gradient(155deg, #1c2420, #2e4638 55%, #7a5932)">
                <a class="brand" href="<%= ctx %>/">
                    <span class="brand-mark">S</span>
                    <span class="brand-text"><b>星选商城</b><span>MERCHANT CENTER</span></span>
                </a>
                <div>
                    <h2>好商品，<br>值得被更多人看见。</h2>
                    <p>在商家中心管理商品、创建广告素材与预算，并提交广告平台审核。广告通过后，在广告投放商工作台启动投放。</p>
                </div>
                <span class="art-stat">电商会员 · 广告投放商</span>
            </section>
            <section class="auth-form-side">
                <h1>商家中心登录</h1>
                <p class="lead">使用电商站商家账号登录，管理商品和广告提交。</p>
                <% if (error != null) { %><div class="form-error" style="margin-top:20px;margin-bottom:0"><%= Html.esc(error) %></div><% } %>
                <form class="form-stack" method="post" action="<%= ctx %>/merchant/login">
                    <input type="hidden" name="next" value="<%= Html.attr(next) %>">
                    <div class="field">
                        <label for="username">商家账号</label>
                        <input class="input" id="username" name="username" value="<%= Html.attr(username) %>" placeholder="例如 xingye" autocomplete="username" required autofocus>
                    </div>
                    <div class="field">
                        <label for="password">密码</label>
                        <input class="input" id="password" name="password" type="password" placeholder="请输入密码" autocomplete="current-password" required>
                    </div>
                    <button class="btn btn-primary btn-lg btn-block" type="submit">登录商家中心</button>
                </form>
                <div class="demo-box">
                    <b>演示商家账号</b>
                    <code>xingye / merchant123</code>
                    <code>shancha / merchant123</code>
                    <code>chenxing / merchant123</code>
                    <code>zhufeng / merchant123</code>
                    <div class="hint" style="margin-top:7px">这些商家同时拥有广告平台的广告投放商账号，用户名与密码相同。</div>
                </div>
                <div class="auth-alt">
                    普通用户？<a href="<%= ctx %>/login">去用户登录</a><br>
                    <a href="<%= ctx %>/">返回商城首页</a>
                </div>
            </section>
        </div>
    </div>
</main>
</body>
</html>
