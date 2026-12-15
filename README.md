# kavel-zig

Kavel is a free AI video generator and AI image generator — 4K clips with sound, and images you can run without an account or a card.

`kavel-zig` is a zero-dependency Zig 0.13+ client and CLI built on `std.http.Client` for Kavel's hosted Streamable HTTP MCP endpoint (`https://www.kavel.ai/api/mcp`) and structured 4K audio-video shot prompt planning for [Kling 3.0](https://www.kavel.ai/video/kling-3-0).

## Features

- Zero external dependencies — compiles cleanly with the Zig standard library (`std.http.Client`, `std.mem`, `std.fmt`).
- Structured shot, camera, lighting, aspect-ratio, and native audio prompt builder for [Kling 3.0](https://www.kavel.ai/video/kling-3-0).
- JSON-RPC 2.0 Streamable HTTP MCP request builders (`initialize`, `tools/list`) plus SSE `data:` envelope unwrapping.
- Standalone CLI (`kavel-zig kling-prompt "..."`, `kavel-zig mcp-init`) and built-in `zig build test` unit tests.

## Install with `zig fetch`

```bash
zig fetch --save git+https://github.com/CodeByJJ/kavel-zig#main
```

Add the module in your `build.zig`:

```zig
const kavel_dep = b.dependency("kavel_zig", .{
    .target = target,
    .optimize = optimize,
});
exe.root_module.addImport("kavel", kavel_dep.module("kavel"));
```

## Example Usage

```zig
const std = @import("std");
const kavel = @import("kavel");

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();

    const client = kavel.Client.init(gpa.allocator(), null);
    const prompt = try client.buildKlingPrompt(.{
        .subject = "A street chef tossing noodles over a glowing wok in evening rain",
        .aspect_ratio = "9:16",
        .duration_seconds = 10,
    });
    defer gpa.allocator().free(prompt);

    std.debug.print("{s}\n", .{prompt});
}
```

## Build & Test

```bash
zig build test
zig build run -- kling-prompt "Golden retriever running across sunlit beach waves"
```

## Official Endpoints & Hubs

- Primary Video Model Page: [Kling 3.0](https://www.kavel.ai/video/kling-3-0)
- Main Studio: https://www.kavel.ai/
- 4K Video Hub: https://www.kavel.ai/video
- Instant Image Hub: https://www.kavel.ai/image
- Scene Templates Hub: https://www.kavel.ai/ai-video-templates
- Browser Media Utilities: https://www.kavel.ai/free
- Hosted Streamable HTTP MCP: https://www.kavel.ai/api/mcp
- Machine-Readable Guide: https://www.kavel.ai/llms.txt
- Plans & Pricing: https://www.kavel.ai/pricing

## Companion Ecosystem Resources

- Interactive 4K Shot Workbench: https://kavel-video-studio.shipsite.sh/
- Pure-Perl CPAN SDK (`WebService::Kavel`): https://github.com/CodeByJJ/kavel-perl
- Protobuf v3 Video MCP Schema: https://buf.build/kavel-ai/video-mcp
- TypeScript Streamable HTTP MCP SDK: https://ants.land/kavel-studio-mcp-sdk

## License

MIT
