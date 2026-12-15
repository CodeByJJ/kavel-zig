const std = @import("std");
const kavel = @import("kavel");

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    const allocator = gpa.allocator();

    const args = try std.process.argsAlloc(allocator);
    defer std.process.argsFree(allocator, args);

    const stdout = std.io.getStdOut().writer();
    const client = kavel.Client.init(allocator, null);

    if (args.len >= 3 and std.mem.eql(u8, args[1], "kling-prompt")) {
        const prompt = try client.buildKlingPrompt(.{ .subject = args[2] });
        defer allocator.free(prompt);
        try stdout.print("{s}\n", .{prompt});
        return;
    }

    if (args.len >= 2 and std.mem.eql(u8, args[1], "mcp-init")) {
        const payload = try client.mcpInitializePayload(1);
        defer allocator.free(payload);
        try stdout.print("{s}\n", .{payload});
        return;
    }

    try stdout.print(
        "kavel-zig 0.1.0 — Zig Streamable HTTP MCP & Kling 3.0 prompt builder\n" ++
        "Usage:\n" ++
        "  kavel-zig kling-prompt \"<subject>\"\n" ++
        "  kavel-zig mcp-init\n" ++
        "Studio: {s}\n" ++
        "Kling 3.0: {s}\n" ++
        "MCP: {s}\n",
        .{ kavel.default_base_url, kavel.kling_3_0_url, kavel.default_mcp_url },
    );
}
