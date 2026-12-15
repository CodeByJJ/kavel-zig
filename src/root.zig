const std = @import("std");

pub const default_base_url = "https://www.kavel.ai";
pub const default_mcp_url = "https://www.kavel.ai/api/mcp";
pub const kling_3_0_url = "https://www.kavel.ai/video/kling-3-0";

pub const ShotSpec = struct {
    subject: []const u8,
    camera: []const u8 = "smooth 35mm dolly-in with natural motion blur",
    lighting: []const u8 = "cinematic golden-hour light with crisp surface detail",
    audio: []const u8 = "synchronized natural ambience and subtle room tone",
    aspect_ratio: []const u8 = "16:9",
    duration_seconds: u8 = 10,
};

pub const Client = struct {
    allocator: std.mem.Allocator,
    base_url: []const u8 = default_base_url,
    mcp_url: []const u8 = default_mcp_url,
    api_key: ?[]const u8 = null,

    pub fn init(allocator: std.mem.Allocator, api_key: ?[]const u8) Client {
        return .{
            .allocator = allocator,
            .api_key = api_key,
        };
    }

    pub fn buildKlingPrompt(self: Client, spec: ShotSpec) ![]u8 {
        return std.fmt.allocPrint(
            self.allocator,
            "{s}, shot with {s}, {s}. Native audio: {s}. Aspect ratio {s}, {d}s duration.",
            .{ spec.subject, spec.camera, spec.lighting, spec.audio, spec.aspect_ratio, spec.duration_seconds },
        );
    }

    pub fn mcpInitializePayload(self: Client, request_id: u32) ![]u8 {
        return std.fmt.allocPrint(
            self.allocator,
            "{{\"jsonrpc\":\"2.0\",\"id\":{d},\"method\":\"initialize\",\"params\":{{\"protocolVersion\":\"2025-03-26\",\"capabilities\":{{}},\"clientInfo\":{{\"name\":\"kavel-zig\",\"version\":\"0.1.0\"}}}}}}",
            .{request_id},
        );
    }

    pub fn mcpToolsListPayload(self: Client, request_id: u32) ![]u8 {
        return std.fmt.allocPrint(
            self.allocator,
            "{{\"jsonrpc\":\"2.0\",\"id\":{d},\"method\":\"tools/list\",\"params\":{{}}}}",
            .{request_id},
        );
    }

    pub fn postMcpRaw(self: Client, json_body: []const u8) ![]u8 {
        var http_client = std.http.Client{ .allocator = self.allocator };
        defer http_client.deinit();

        var response_buf = std.ArrayList(u8).init(self.allocator);
        errdefer response_buf.deinit();

        var extra_headers_buf: [3]std.http.Header = undefined;
        var header_count: usize = 2;
        extra_headers_buf[0] = .{ .name = "content-type", .value = "application/json" };
        extra_headers_buf[1] = .{ .name = "accept", .value = "application/json, text/event-stream" };

        var auth_header_val: ?[]u8 = null;
        defer if (auth_header_val) |v| self.allocator.free(v);
        if (self.api_key) |key| {
            auth_header_val = try std.fmt.allocPrint(self.allocator, "Bearer {s}", .{key});
            extra_headers_buf[2] = .{ .name = "authorization", .value = auth_header_val.? };
            header_count = 3;
        }

        _ = try http_client.fetch(.{
            .location = .{ .url = self.mcp_url },
            .method = .POST,
            .payload = json_body,
            .extra_headers = extra_headers_buf[0..header_count],
            .response_storage = .{ .dynamic = &response_buf },
        });
        return response_buf.toOwnedSlice();
    }
};

pub fn extractSseDataLine(raw: []const u8) []const u8 {
    var lines = std.mem.splitScalar(u8, raw, '\n');
    while (lines.next()) |line| {
        const trimmed = std.mem.trim(u8, line, " \r\t");
        if (std.mem.startsWith(u8, trimmed, "data:")) {
            return std.mem.trimLeft(u8, trimmed["data:".len..], " \t");
        }
    }
    return std.mem.trim(u8, raw, " \r\n\t");
}

test "buildKlingPrompt formats shot and audio fields" {
    const client = Client.init(std.testing.allocator, null);
    const prompt = try client.buildKlingPrompt(.{
        .subject = "A surfer carving through a glowing turquoise wave at dawn",
        .aspect_ratio = "9:16",
        .duration_seconds = 10,
    });
    defer std.testing.allocator.free(prompt);

    try std.testing.expect(std.mem.indexOf(u8, prompt, "glowing turquoise wave") != null);
    try std.testing.expect(std.mem.indexOf(u8, prompt, "9:16") != null);
    try std.testing.expect(std.mem.indexOf(u8, prompt, "10s duration") != null);
}

test "mcpInitializePayload emits valid jsonrpc envelope" {
    const client = Client.init(std.testing.allocator, null);
    const payload = try client.mcpInitializePayload(1);
    defer std.testing.allocator.free(payload);

    try std.testing.expect(std.mem.indexOf(u8, payload, "\"jsonrpc\":\"2.0\"") != null);
    try std.testing.expect(std.mem.indexOf(u8, payload, "\"method\":\"initialize\"") != null);
}

test "extractSseDataLine unwraps event-stream payload" {
    const raw = "event: message\ndata: {\"jsonrpc\":\"2.0\",\"id\":1,\"result\":{}}\n\n";
    const extracted = extractSseDataLine(raw);
    try std.testing.expectEqualStrings("{\"jsonrpc\":\"2.0\",\"id\":1,\"result\":{}}", extracted);
}
