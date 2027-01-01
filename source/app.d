module app;

import envsafe.cli;
import std.stdio : stdin, stdout, stderr;
import std.process : environment;
import dui.cli_launch : CliLaunchSpec;
import dui.window.cli_launch_window : runCliWithLaunchWindow;
import tgc.gcobj;

// A piped parent (an MCP client) already handed us pipes. Leave them alone.
// A terminal did not, and a windowed exe is not attached to that console yet,
// so bind the C streams back to it. Never allocate a console: `mcp` must not
// open a window when nobody is sitting at a terminal.
version (Windows)
shared static this()
{
    import core.stdc.stdio : FILE, freopen, stderr, stdin, stdout;
    import core.sys.windows.winbase : FILE_TYPE_DISK, FILE_TYPE_PIPE, GetFileType,
        GetStdHandle, INVALID_HANDLE_VALUE, STD_ERROR_HANDLE, STD_INPUT_HANDLE,
        STD_OUTPUT_HANDLE;
    import core.sys.windows.wincon : ATTACH_PARENT_PROCESS, AttachConsole;

    static bool boundToStream(void* handle)
    {
        if (handle is null || handle == INVALID_HANDLE_VALUE)
            return false;
        const kind = GetFileType(handle);
        return kind == FILE_TYPE_PIPE || kind == FILE_TYPE_DISK;
    }

    auto hIn = GetStdHandle(STD_INPUT_HANDLE);
    auto hOut = GetStdHandle(STD_OUTPUT_HANDLE);
    auto hErr = GetStdHandle(STD_ERROR_HANDLE);
    if (boundToStream(hIn) && boundToStream(hOut) && boundToStream(hErr))
        return;
    if (!AttachConsole(ATTACH_PARENT_PROCESS))
        return;

    static void rebind(void* handle, const(char)* device, const(char)* mode, FILE* stream)
    {
        if (!boundToStream(handle))
            freopen(device, mode, stream);
    }

    rebind(hIn, "CONIN$", "r", stdin);
    rebind(hOut, "CONOUT$", "w", stdout);
    rebind(hErr, "CONOUT$", "w", stderr);
}

int main(string[] args)
{
    // `mcp` talks JSON-RPC on stdin/stdout. Do not capture those streams.
    if (args.length >= 2 && args[1] == "mcp")
        return runEnvsafeCli(args);
    CliLaunchSpec spec;
    spec.toolName = "Envsafe";
    return runCliWithLaunchWindow(spec, () => runEnvsafeCli(args));
}

int runEnvsafeCli(string[] args)
{
    Io io;
    io.readStdin = () {
        import std.array : appender;
        auto a = appender!string;
        foreach (ubyte[] chunk; stdin.byChunk(4096))
            a.put(cast(const(char)[]) chunk);
        return a.data;
    };
    io.out_ = (string s) { stdout.write(s); stdout.flush(); };
    io.err = (string s) { stderr.write(s); stderr.flush(); };
    io.getEnv = (string k) => environment.get(k, null);
    return run(args[1 .. $], io);
}
