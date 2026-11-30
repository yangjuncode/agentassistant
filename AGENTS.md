# Agent 工作说明

## 验证注意事项

- `go test ./...` 需要 `www/dist` 中至少有一个非隐藏文件，因为 `www/www.go` 使用 `go:embed dist`；仓库本身不提交该构建产物。可先构建 Web，或仅为本地测试临时放入一个非隐藏占位文件并在测试后删除。
- `flutterclient` 当前有大量既有 info 级 lint（主要是新版本 Flutter 的 deprecation 提示），因此 `flutter analyze` 即使无 warning/error 也可能返回非零；检查输出中是否出现 ` warning ` 或 ` error `。
- `web` 的 `vue-tsc`/`quasar build` 在当前 pnpm 严格隔离安装下会被既有脚手架文件 `src/stores/example-store.ts` 的 `import.meta.hot` 类型问题阻塞；这与业务代码无关。`pnpm run lint` 可正常验证 Web 源码风格。
