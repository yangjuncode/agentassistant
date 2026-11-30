# Agent 工作说明

## 验证注意事项

- `www/dist/embed.keep` 是刻意提交的小占位文件：`www/www.go` 使用 `go:embed dist`，它保证干净检出时纯 Go 编译/测试不因缺少目录而失败；不要删除。完整服务器构建应先跑 `web/build.sh` 生成真正的 Web UI。
- `flutterclient` 当前有大量既有 info 级 lint（主要是新版本 Flutter 的 deprecation 提示），因此 `flutter analyze` 即使无 warning/error 也可能返回非零；检查输出中是否出现 ` warning ` 或 ` error `。
- 当前 pnpm 会拦截依赖安装脚本（如 esbuild/inotify）并返回 `ERR_PNPM_IGNORED_BUILDS`；不要为了绕过它修改供应链安全配置。若干净环境安装失败，需要用户按 pnpm 提示审批构建脚本。
