//! Request and response tests for the admin, skills, safety, decisions and
//! content provenance endpoints.

const std = @import("std");
const testing = std.testing;
const Client = @import("../../Client.zig");
const MockTransport = @import("../../transport.zig").MockTransport;
const errors = @import("../../errors.zig");
const decisions = @import("../decisions.zig");
const resource_util = @import("../resource_util.zig");

fn adminClient(mock: *MockTransport) !Client {
    return Client.init(testing.allocator, testing.io, .{
        .api_key = "sk-user",
        .admin_api_key = "sk-admin",
        .transport = mock.transport(),
    });
}

const role_json =
    \\{"id":"role_1","name":"Reader","object":"role","permissions":["api.files.read"],"predefined_role":false,"resource_type":"api.organization","description":null}
;

test "admin endpoints use the admin key" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body = role_json });
    var client = try adminClient(&mock);
    defer client.deinit();

    const role = try client.admin().organization().roles().retrieve("role_1", .{});
    defer role.deinit();
    try testing.expectEqualStrings("Reader", role.value.name);
    try testing.expectEqualStrings("api.files.read", role.value.permissions[0]);

    const req = mock.requests.items[0];
    try testing.expectEqual(std.http.Method.GET, req.method);
    try testing.expectEqualStrings("https://api.openai.com/v1/organization/roles/role_1", req.url);
    try testing.expectEqualStrings("Bearer sk-admin", req.header("Authorization").?);
}

test "admin endpoints fail without an admin key" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    var client = try Client.init(testing.allocator, testing.io, .{ .api_key = "sk-user", .transport = mock.transport() });
    defer client.deinit();
    try testing.expectError(error.MissingApiKey, client.admin().organization().roles().retrieve("role_1", .{}));
    try testing.expectEqual(@as(usize, 0), mock.requests.items.len);
}

test "a client can be built with only an admin key" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    var client = try Client.init(testing.allocator, testing.io, .{ .admin_api_key = "sk-admin", .transport = mock.transport() });
    defer client.deinit();
    // Regular endpoints need the normal key.
    try testing.expectError(error.MissingApiKey, client.models().list(.{}));
}

test "initFromEnv reads OPENAI_ADMIN_KEY" {
    var env: std.process.Environ.Map = .init(testing.allocator);
    defer env.deinit();
    try env.put("OPENAI_ADMIN_KEY", "sk-admin-env");
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    var client = try Client.initFromEnv(testing.allocator, testing.io, &env, .{ .transport = mock.transport() });
    defer client.deinit();
    try testing.expectEqualStrings("sk-admin-env", client.admin_api_key.?);
    try testing.expect(client.api_key == null);
}

test "nested admin resources build paths, bodies and queries" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body =
        \\{"group":{"id":"g 1","created_at":1,"name":"Eng","object":"group","scim_managed":false},"object":"group.role","role":
    ++ role_json ++ "}" });
    try mock.reply(.{ .body = "{\"object\":\"list\",\"data\":[" ++ role_json ++ "],\"has_more\":true,\"next\":\"cur_2\"}" });
    try mock.reply(.{ .body = "{\"object\":\"group.role.deleted\",\"deleted\":true}" });
    var client = try adminClient(&mock);
    defer client.deinit();
    const roles = client.admin().organization().groups().roles();

    const created = try roles.create("g 1", .{ .role_id = "role_1" }, .{});
    defer created.deinit();
    try testing.expectEqualStrings("Reader", created.value.role.name);

    const page = try roles.list("g 1", .{ .limit = 10, .after = "cur_1" }, .{});
    defer page.deinit();
    try testing.expectEqual(@as(usize, 1), page.value.data.len);
    try testing.expectEqualStrings("cur_2", page.value.nextCursor().?);

    const del = try roles.delete("g 1", "role_1", .{});
    defer del.deinit();

    const reqs = mock.requests.items;
    try testing.expectEqual(std.http.Method.POST, reqs[0].method);
    try testing.expectEqualStrings("https://api.openai.com/v1/organization/groups/g%201/roles", reqs[0].url);
    try testing.expectEqualStrings("{\"role_id\":\"role_1\"}", reqs[0].body.?);
    try testing.expectEqualStrings("https://api.openai.com/v1/organization/groups/g%201/roles?after=cur_1&limit=10", reqs[1].url);
    try testing.expectEqual(std.http.Method.DELETE, reqs[2].method);
    try testing.expectEqualStrings("https://api.openai.com/v1/organization/groups/g%201/roles/role_1", reqs[2].url);
}

test "project api key update leaves path params out of the body" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body =
        \\{"id":"key_1","created_at":1,"name":"k","object":"organization.project.api_key","owner":{"type":"user"},"owner_project_access":"active","redacted_value":"sk-...abc"}
    });
    var client = try adminClient(&mock);
    defer client.deinit();
    const key = try client.admin().organization().projects().apiKeys().update("proj_1", "key_1", .{ .scopes = &.{"api.all.read"} }, .{});
    defer key.deinit();
    try testing.expectEqualStrings("sk-...abc", key.value.redacted_value);
    try testing.expectEqualStrings("https://api.openai.com/v1/organization/projects/proj_1/api_keys/key_1", mock.requests.items[0].url);
    try testing.expectEqualStrings("{\"scopes\":[\"api.all.read\"]}", mock.requests.items[0].body.?);
}

test "usage queries encode arrays and parse buckets" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body =
        \\{"object":"page","has_more":false,"next_page":null,"data":[{"object":"bucket","start_time":100,"end_time":200,"results":[{"object":"organization.usage.completions.result","input_tokens":50,"output_tokens":7,"num_model_requests":2,"model":"gpt-4o"}]}]}
    });
    var client = try adminClient(&mock);
    defer client.deinit();
    const usage = try client.admin().organization().usage().completions(.{
        .start_time = 100,
        .bucket_width = "1d",
        .models = &.{ "gpt-4o", "o3" },
    }, .{});
    defer usage.deinit();
    const result = usage.value.data[0].results[0];
    try testing.expectEqual(@as(?i64, 50), result.input_tokens);
    try testing.expectEqualStrings("gpt-4o", result.model.?);
    try testing.expectEqualStrings(
        "https://api.openai.com/v1/organization/usage/completions?start_time=100&bucket_width=1d&models[]=gpt-4o&models[]=o3",
        mock.requests.items[0].url,
    );
}

test "certificate activation posts and returns a page" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body =
        \\{"object":"list","data":[{"id":"cert_1","active":true,"created_at":5,"name":"c","object":"organization.certificate","certificate_details":{"valid_at":1,"expires_at":2}}]}
    });
    var client = try adminClient(&mock);
    defer client.deinit();
    const page = try client.admin().organization().certificates().activate(.{ .certificate_ids = &.{"cert_1"} }, .{});
    defer page.deinit();
    try testing.expect(page.value.data[0].active);
    try testing.expect(page.value.nextCursor() == null);
    try testing.expectEqual(std.http.Method.POST, mock.requests.items[0].method);
    try testing.expectEqualStrings("{\"certificate_ids\":[\"cert_1\"]}", mock.requests.items[0].body.?);
}

test "admin errors fill ErrorInfo" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .status = 403, .body =
        \\{"error":{"message":"Admin key required","type":"invalid_request_error","code":"forbidden"}}
    });
    var client = try adminClient(&mock);
    defer client.deinit();
    var info: errors.ErrorInfo = .{};
    defer info.deinit();
    try testing.expectError(error.PermissionDenied, client.admin().organization().invites().retrieve("inv_1", .{ .error_info = &info }));
    try testing.expectEqualStrings("Admin key required", info.message.?);
}

const skill_json =
    \\{"id":"skill_1","created_at":1,"default_version":"1","description":"d","latest_version":"2","name":"pdf","object":"skill"}
;

test "skills create uploads files as multipart" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body = skill_json });
    var client = try Client.init(testing.allocator, testing.io, .{ .api_key = "sk-user", .admin_api_key = "sk-admin", .transport = mock.transport() });
    defer client.deinit();
    const skill = try client.skills().create(.{ .files = &.{
        .{ .filename = "SKILL.md", .data = "# pdf", .content_type = "text/markdown" },
        .{ .filename = "run.py", .data = "print(1)" },
    } }, .{});
    defer skill.deinit();
    try testing.expectEqualStrings("pdf", skill.value.name);

    const req = mock.requests.items[0];
    try testing.expectEqualStrings("https://api.openai.com/v1/skills", req.url);
    // Skills use the normal API key.
    try testing.expectEqualStrings("Bearer sk-user", req.header("Authorization").?);
    const ct = req.header("Content-Type").?;
    try testing.expect(std.mem.startsWith(u8, ct, "multipart/form-data; boundary="));
    const body = req.body.?;
    try testing.expect(std.mem.indexOf(u8, body, "name=\"files[]\"; filename=\"SKILL.md\"\r\nContent-Type: text/markdown\r\n\r\n# pdf\r\n") != null);
    try testing.expect(std.mem.indexOf(u8, body, "filename=\"run.py\"\r\nContent-Type: application/octet-stream\r\n\r\nprint(1)\r\n") != null);
    try testing.expect(std.mem.endsWith(u8, body, "--\r\n"));
}

test "skills list, update, content download and versions" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body = "{\"object\":\"list\",\"data\":[" ++ skill_json ++ "],\"has_more\":true,\"first_id\":\"skill_1\",\"last_id\":\"skill_1\"}" });
    try mock.reply(.{ .body = skill_json });
    try mock.reply(.{ .body = "PK\x03\x04zip" });
    try mock.reply(.{ .body =
        \\{"id":"skillver_1","created_at":1,"description":"d","name":"pdf","object":"skill.version","skill_id":"skill_1","version":"2"}
    });
    var client = try Client.init(testing.allocator, testing.io, .{ .api_key = "sk-user", .transport = mock.transport() });
    defer client.deinit();

    const page = try client.skills().list(.{ .order = "desc" }, .{});
    defer page.deinit();
    try testing.expectEqualStrings("skill_1", page.value.nextCursor().?);

    const updated = try client.skills().update("skill_1", .{ .default_version = "2" }, .{});
    defer updated.deinit();

    const zip = try client.skills().content().retrieve("skill_1", .{});
    defer testing.allocator.free(zip);
    try testing.expectEqualStrings("PK\x03\x04zip", zip);

    const ver = try client.skills().versions().retrieve("skill_1", "2", .{});
    defer ver.deinit();
    try testing.expectEqualStrings("skillver_1", ver.value.id);

    const reqs = mock.requests.items;
    try testing.expectEqualStrings("https://api.openai.com/v1/skills?order=desc", reqs[0].url);
    try testing.expectEqualStrings("{\"default_version\":\"2\"}", reqs[1].body.?);
    try testing.expectEqualStrings("https://api.openai.com/v1/skills/skill_1/content", reqs[2].url);
    try testing.expectEqualStrings("application/binary", reqs[2].header("Accept").?);
    try testing.expectEqualStrings("https://api.openai.com/v1/skills/skill_1/versions/2", reqs[3].url);
}

test "safety alerts and cases" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body =
        \\{"id":"alert_1","created_at":9,"error_type":"cyber","model":"gpt-5","object":"safety.alert","reason":null,"request_id":"req_1","request_paused":true,"response_id":"resp_1"}
    });
    try mock.reply(.{ .body =
        \\{"id":"case_1","created_at":9,"entity_identifier":"user-1","object":"safety.case","reason":"r","notice":{"type":"warning"}}
    });
    var client = try Client.init(testing.allocator, testing.io, .{ .api_key = "sk-user", .transport = mock.transport() });
    defer client.deinit();
    const alert = try client.safety().alerts().retrieve("alert_1", .{});
    defer alert.deinit();
    try testing.expect(alert.value.request_paused);
    const case = try client.safety().cases().retrieve("case_1", .{});
    defer case.deinit();
    try testing.expectEqualStrings("user-1", case.value.entity_identifier);
    try testing.expectEqualStrings("https://api.openai.com/v1/safety/alerts/alert_1", mock.requests.items[0].url);
    try testing.expectEqualStrings("https://api.openai.com/v1/safety/cases/case_1", mock.requests.items[1].url);
}

test "decisions create" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body =
        \\{"model":"gpt-6-luna","answers":[
        \\ {"type":"predicate","name":"spam","probability":0.9},
        \\ {"type":"choice","name":"lang","choice":"en","confidence":0.8,"probabilities":[{"value":"en","probability":0.8},{"value":true,"probability":0.2}]},
        \\ {"type":"score","name":null,"score":3,"confidence":0.7,"probabilities":[{"label":"ok","value":3,"probability":0.7}]},
        \\ {"type":"refusal","name":"x"}],
        \\ "usage":{"input_tokens":10,"output_tokens":2,"total_tokens":12,"input_tokens_details":{"cached_tokens":0,"cache_write_tokens":0},"output_tokens_details":{"reasoning_tokens":1}}}
    });
    var client = try Client.init(testing.allocator, testing.io, .{ .api_key = "sk-user", .transport = mock.transport() });
    defer client.deinit();
    const res = try client.decisions().create(.{
        .model = "gpt-6-luna",
        .input = .{ .string = "Buy cheap watches now!!!" },
        .questions = &.{
            .{ .predicate = .{ .name = "spam", .instructions = .{ .string = "Is this spam?" } } },
        },
    }, .{});
    defer res.deinit();
    const answers = res.value.answers;
    try testing.expectEqual(@as(usize, 4), answers.len);
    try testing.expectEqual(@as(?f64, 0.9), answers[0].probability);
    try testing.expectEqualStrings("en", answers[1].choice.?.string);
    try testing.expectEqual(@as(?f64, 3), answers[2].score);
    try testing.expectEqualStrings("refusal", answers[3].@"type".?);
    try testing.expectEqual(@as(i64, 12), res.value.usage.total_tokens);

    try testing.expectEqualStrings("https://api.openai.com/v1/decisions", mock.requests.items[0].url);
    try testing.expectEqualStrings(
        \\{"input":"Buy cheap watches now!!!","model":"gpt-6-luna","questions":[{"instructions":"Is this spam?","type":"predicate","name":"spam"}]}
    , mock.requests.items[0].body.?);
    // The named variant types stay available for callers.
    _ = decisions.Decision.AnswerResourceScore;
}

test "content provenance check uploads a file" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body =
        \\{"created_at":1,"object":"content_provenance_check","results":[{"type":"c2pa","outcome":"verified","validation_state":"valid","issuer":"OpenAI"},{"type":"synthid","outcome":"not_detected"}]}
    });
    var client = try Client.init(testing.allocator, testing.io, .{ .api_key = "sk-user", .transport = mock.transport() });
    defer client.deinit();
    const res = try client.contentProvenanceChecks().create(.{ .file = .{ .filename = "a.png", .data = "\x89PNG", .content_type = "image/png" } }, .{});
    defer res.deinit();
    try testing.expectEqualStrings("OpenAI", res.value.results[0].issuer.?);
    try testing.expectEqualStrings("synthid", res.value.results[1].@"type".?);
    const body = mock.requests.items[0].body.?;
    try testing.expect(std.mem.indexOf(u8, body, "name=\"file\"; filename=\"a.png\"\r\nContent-Type: image/png\r\n\r\n\x89PNG\r\n") != null);
}

test "list nextCursor falls back to the last item id" {
    const Item = struct { id: []const u8 };
    const items = [_]Item{.{ .id = "x" }};
    const page: resource_util.List(Item) = .{ .data = &items, .has_more = true };
    try testing.expectEqualStrings("x", page.nextCursor().?);
}

test "health alert rules page with the page cursor" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body = "{\"object\":\"list\",\"data\":[],\"has_more\":true,\"next\":\"tok_2\"}" });
    var client = try adminClient(&mock);
    defer client.deinit();
    const page = try client.admin().organization().health().alertRules().list(.{ .page = "tok_1", .limit = 5 }, .{});
    defer page.deinit();
    try testing.expectEqualStrings("tok_2", page.value.nextCursor().?);
    try testing.expectEqualStrings("https://api.openai.com/v1/organization/health/alert_rules?page=tok_1&limit=5", mock.requests.items[0].url);
}

test "lists whose params omit the base after still take a limit" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body = "{\"object\":\"list\",\"data\":[],\"has_more\":false}" });
    var client = try adminClient(&mock);
    defer client.deinit();
    const page = try client.admin().organization().adminAPIKeys().list(.{ .limit = 3, .after = "key_9" }, .{});
    defer page.deinit();
    try testing.expectEqualStrings("https://api.openai.com/v1/organization/admin_api_keys?limit=3&after=key_9", mock.requests.items[0].url);
}

test "update params can send an explicit null" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body = role_json });
    var client = try adminClient(&mock);
    defer client.deinit();
    const role = try client.admin().organization().roles().update("role_1", .{
        .description = .null,
        .role_name = .{ .value = "Reader" },
    }, .{});
    defer role.deinit();
    try testing.expectEqualStrings("{\"description\":null,\"role_name\":\"Reader\"}", mock.requests.items[0].body.?);
}

test "union params serialize the chosen variant with its type" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .status = 400, .body = "{\"error\":{\"message\":\"bad\"}}" });
    var client = try adminClient(&mock);
    defer client.deinit();
    try testing.expectError(error.BadRequest, client.admin().organization().health().alertRules().create(.{
        .name = "errors",
        .condition = .{ .error_rate = .{ .threshold = 0.1, .window_seconds = 300 } },
        .filters = .{ .value = .{ .models = .null } },
    }, .{}));
    try testing.expectEqualStrings(
        \\{"condition":{"threshold":0.1,"type":"error_rate","window_seconds":300},"name":"errors","filters":{"models":null}}
    , mock.requests.items[0].body.?);
}

test "a caller Authorization header replaces a missing key" {
    var mock: MockTransport = .init(testing.allocator);
    defer mock.deinit();
    try mock.reply(.{ .body = "{\"object\":\"list\",\"data\":[]}" });
    var client = try Client.init(testing.allocator, testing.io, .{ .admin_api_key = "sk-admin", .transport = mock.transport() });
    defer client.deinit();
    const list = try client.models().list(.{ .extra_headers = &.{.{ .name = "authorization", .value = "Bearer proxy" }} });
    defer list.deinit();
    try testing.expectEqualStrings("Bearer proxy", mock.requests.items[0].header("Authorization").?);

    const auth = (try client.authHeader(testing.allocator, .{ .auth = .admin_api_key })).?;
    defer testing.allocator.free(auth);
    try testing.expectEqualStrings("Bearer sk-admin", auth);
}
