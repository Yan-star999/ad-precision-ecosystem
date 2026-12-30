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
            <section class="auth-art">
                <a class="brand" href="<%= ctx %>/">
                    <span class="brand-mark">S</span>
                    <span class="brand-text"><b>星选商城</b><span>STARMALL · SELECT</span></span>
                </a>
                <div>
                    <h2>你看到的，<br>会变成下一屏的广告。</h2>
                    <p>登录后，你的商品浏览会以固定访客标识实时同步到广告平台。带着这个标识打开媒体网站，就能看到与你兴趣相关的广告。</p>
                </div>
                <span class="art-stat">一次浏览 · 全媒体精准触达</span>
            </section>
            <section class="auth-form-side">
                <h1>登录星选商城</h1>
                <p class="lead">切换为固定用户身份，浏览记录会稳定保存在你的账号下。</p>
                <% if (error != null) { %><div class="form-error" style="margin-top:20px;margin-bottom:0"><%= Html.esc(error) %></div><% } %>
                <form class="form-stack" method="post" action="<%= ctx %>/login">
                    <input type="hidden" name="next" value="<%= Html.attr(next) %>">
                    <div class="field">
                        <label for="username">登录账号</label>
                        <input class="input" id="username" name="username" value="<%= Html.attr(username) %>" placeholder="例如 lin" autocomplete="username" required autofocus>
                    </div>
                    <div class="field">
                        <label for="password">密码</label>
                        <input class="input" id="password" name="password" type="password" placeholder="请输入密码" autocomplete="current-password" required>
                    </div>
                    <button class="btn btn-primary btn-lg btn-block" type="submit">登录并开启精准浏览</button>
                </form>
                <div class="demo-box">
                    <b>演示用户账号</b>
                    <code>lin / shop123</code>
                    <code>chen / shop123</code>
                    <div class="hint" style="margin-top:7px">lin 对数码感兴趣，chen 对美妆与食品感兴趣；你也可以不登录，以游客身份体验。</div>
                </div>
                <div class="auth-alt">
                    想管理商品和投放广告？<a href="<%= ctx %>/merchant/login">进入商家中心</a><br>
                    <a href="<%= ctx %>/">先随便逛逛（游客身份）</a>
                </div>
            </section>
        </div>
    </div>
</main>
</body>
</html>
