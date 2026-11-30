import { writeFileSync } from 'node:fs';

// Go 的 //go:embed dist 指令要求目录在编译期至少存在一个文件。
// Quasar 构建会清空输出目录，因此在每次 Web 构建后补回该占位文件；
// 干净检出中也会提交同一个文件，使纯 Go 编译/测试不因缺少 dist 而失败。
writeFileSync(
  new URL('../../www/dist/embed.keep', import.meta.url),
  'This file keeps the embedded web asset directory present for Go builds.\n',
);
