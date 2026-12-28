// WEB HELPER for the ColorOS phone in Roblox.
//
// Roblox has no browser, so this small program runs the real pages, scripts included: it starts the Microsoft Edge that is already on
// this PC without a window, and passes on what it shows. The phone gets pictures of the page and sends back touches and keys, and how loud it is.
//
//   phone in Roblox  <-- pictures, addresses, titles ---  this helper  <--->  Microsoft Edge (hidden)
//                    --- touches, keys, addresses ---->
//
// Only programs on this PC can reach it, and web pages in your browsers are turned away (see Listen).
// Edge keeps its cookies in the folder "profile" next to this file, apart from your own Edge.
// Games of Roblox itself only run in Google Chrome, so those pages get a hidden Chrome of their own, see "game" below. Nothing of this
// program runs inside them. You sign in with RobloxSignIn.cmd; what Chrome keeps is in "profile-chrome". NEVER give that folder to anyone.
// Start it with StartWebHelper.cmd. Closing the window ends Edge too.
// It also cuts the photos and videos of the phone's camera out of the ones that Roblox makes of the whole screen, see Hand.

using System;
using System.Collections;
using System.Collections.Concurrent;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;
using System.Net;
using System.Net.WebSockets;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;
using System.Threading.Tasks;
using System.Web.Script.Serialization;
using Map = System.Collections.Generic.Dictionary<string, object>;

static class Program
{
    public const int Port = 17317;
    public const int Version = 1;

    static int Main(string[] args)
    {
        string folder = AppDomain.CurrentDomain.BaseDirectory;
        Console.Title = "Web helper for the ColorOS phone";
        try { Run(folder).Wait(); return 0; }
        catch (Exception e) { Console.WriteLine(); Console.WriteLine(Log.Reason(e)); return 1; }
    }

    static async Task Run(string folder)
    {
        HttpListener door = new HttpListener();
        door.Prefixes.Add("http://localhost:" + Port + "/");
        try { door.Start(); }
        catch (HttpListenerException) { throw new Exception("The helper is running already (port " + Port + " is taken)."); }
        Film.Clear();
        Edge edge = new Edge(folder);
        await edge.Start();
        Console.WriteLine("Ready. Open Chrome on the phone in Roblox. Keep this window open, close it to stop.");
        while (true)
        {
            HttpListenerContext visit = await door.GetContextAsync();
            Task ignore = Listen(visit, edge);
        }
    }

    static async Task Listen(HttpListenerContext visit, Edge edge)
    {
        try
        {
            // A web page in a browser on this PC could knock here too. Browsers always say where the page came from, so those are refused.
            string from = visit.Request.Headers["Origin"];
            bool isPage = !string.IsNullOrEmpty(from) && from != "http://localhost:" + Port;
            if (isPage || !visit.Request.IsWebSocketRequest || !IPAddress.IsLoopback(visit.Request.RemoteEndPoint.Address))
            {
                visit.Response.StatusCode = isPage ? 403 : 426;
                visit.Response.Close();
                return;
            }
            WebSocket socket = (await visit.AcceptWebSocketAsync(null)).WebSocket;
            Console.WriteLine("A phone is connected.");
            Phone phone = new Phone(socket, edge);
            try { await phone.Serve(); }
            finally { phone.End(); Console.WriteLine("The phone is gone."); }
        }
        catch (Exception e) { Log.Write(e); }
    }
}

static class Log
{
    public static string Reason(Exception e)
    {
        while (e.InnerException != null) e = e.InnerException;
        return e.Message;
    }
    public static void Write(Exception e)
    {
        if (!(e is WebSocketException) && !(e is OperationCanceledException) && !(e is ObjectDisposedException)) Console.WriteLine("! " + Reason(e));
    }
}

static class Json
{
    // One for each call: it isn't made to be shared between threads
    static JavaScriptSerializer Make() { return new JavaScriptSerializer { MaxJsonLength = int.MaxValue, RecursionLimit = 200 }; }
    public static string Write(object value) { return Make().Serialize(value); }
    public static Map Read(string text) { return Make().DeserializeObject(text) as Map; }
    public static object Get(Map map, params string[] path)
    {
        object at = map;
        foreach (string name in path)
        {
            Map here = at as Map;
            if (here == null || !here.TryGetValue(name, out at)) return null;
        }
        return at;
    }
    public static string Text(Map map, params string[] path) { return Get(map, path) as string; }
    public static double Number(Map map, string name, double without)
    {
        object value = Get(map, name);
        return value is int || value is double || value is decimal || value is long ? Convert.ToDouble(value) : without;
    }
    public static bool Yes(Map map, string name) { return Get(map, name) as bool? == true; }
}

// A web socket that sends one message at a time, in order
class Line
{
    readonly WebSocket socket;
    readonly SemaphoreSlim turn = new SemaphoreSlim(1, 1);
    public Line(WebSocket socket) { this.socket = socket; }

    public async Task Send(byte[] data, int length, WebSocketMessageType kind)
    {
        await turn.WaitAsync();
        try { if (socket.State == WebSocketState.Open) await socket.SendAsync(new ArraySegment<byte>(data, 0, length), kind, true, CancellationToken.None); }
        catch (Exception e) { Log.Write(e); }
        finally { turn.Release(); }
    }
    public Task Send(object message)
    {
        byte[] data = Encoding.UTF8.GetBytes(Json.Write(message));
        return Send(data, data.Length, WebSocketMessageType.Text);
    }
    // The next whole message, or null when the other side is gone
    byte[] room = new byte[1 << 16];
    public async Task<string> Receive()
    {
        int filled = 0;
        while (true)
        {
            if (filled == room.Length) Array.Resize(ref room, room.Length * 2);
            WebSocketReceiveResult part;
            try { part = await socket.ReceiveAsync(new ArraySegment<byte>(room, filled, room.Length - filled), CancellationToken.None); }
            catch (Exception e) { Log.Write(e); return null; }
            if (part.MessageType == WebSocketMessageType.Close) return null;
            filled += part.Count;
            if (part.EndOfMessage) return Encoding.UTF8.GetString(room, 0, filled);
        }
    }
}

// EDGE ----------------------------------------------------------------
// Talks to the hidden Edge: https://chromedevtools.github.io/devtools-protocol/
class Edge
{
    readonly string folder;
    Line line;
    int number;
    readonly ConcurrentDictionary<int, TaskCompletionSource<Map>> asked = new ConcurrentDictionary<int, TaskCompletionSource<Map>>();
    readonly ConcurrentDictionary<string, Page> pages = new ConcurrentDictionary<string, Page>(); // by session
    public string Brand;
    readonly bool isChrome; // for games
    readonly string name;
    public Edge(string folder, bool isChrome = false) { this.folder = folder; this.isChrome = isChrome; name = isChrome ? "Google Chrome" : "Microsoft Edge"; }

    string Find()
    {
        foreach (string root in new[] { "ProgramFiles(x86)", "ProgramFiles", "LocalAppData" })
        {
            string file = Path.Combine(Environment.GetEnvironmentVariable(root) ?? "", isChrome ? @"Google\Chrome\Application\chrome.exe" : @"Microsoft\Edge\Application\msedge.exe");
            if (File.Exists(file)) return file;
        }
        throw new Exception(name + " was not found on this PC.");
    }

    // The Chrome for games runs only while a game is open: it needs a lot of memory
    static readonly SemaphoreSlim turn = new SemaphoreSlim(1, 1);
    static Edge chrome;
    static int games;
    public static async Task<Edge> ForGame()
    {
        await turn.WaitAsync();
        try
        {
            if (chrome == null || chrome.gone)
            {
                Edge one = new Edge(AppDomain.CurrentDomain.BaseDirectory, true);
                await one.Start();
                chrome = one;
                games = 0;
            }
            games++;
            return chrome;
        }
        finally { turn.Release(); }
    }
    public async Task GameEnded()
    {
        await turn.WaitAsync();
        try
        {
            if (chrome != this || --games > 0) return;
            chrome = null;
            Task ignore = Ask("Browser.close", null, null); // it saves its cookies first
        }
        finally { turn.Release(); }
    }
    volatile bool gone;

    public async Task Start()
    {
        string profile = Path.Combine(folder, isChrome ? "profile-chrome" : "profile"), note = Path.Combine(profile, "DevToolsActivePort");
        Directory.CreateDirectory(profile);
        File.Delete(note);
        string with = string.Join(" ", new[] {
            "--headless=new", "--remote-debugging-port=0", "--user-data-dir=\"" + profile + "\"", "--no-first-run", "--no-default-browser-check",
            "--disable-extensions", "--disable-sync", "--hide-scrollbars", "about:blank",
            "--force-device-scale-factor=1.5", // without it pictures are never sharper than 1:1
        });
        Process edge;
        if (isChrome) edge = Backstage.Start(Find(), with);
        else
        {
            edge = Process.Start(new ProcessStartInfo(Find(), with) { UseShellExecute = false, RedirectStandardError = true });
            edge.ErrorDataReceived += delegate { }; // its own notes are thrown away
            edge.BeginErrorReadLine();
        }
        Leash.Tie(edge);
        for (int wait = 0; !File.Exists(note); wait++)
        {
            if (wait > 150 || edge.HasExited) throw new Exception(name + " did not start." + (isChrome ? " Is the sign-in window still open? Close it." : ""));
            await Task.Delay(100);
        }
        string[] lines = new string[0];
        while (lines.Length < 2)
        {
            await Task.Delay(50);
            try { lines = File.ReadAllLines(note); } catch (IOException) { }
        }
        ClientWebSocket socket = new ClientWebSocket();
        await socket.ConnectAsync(new Uri("ws://127.0.0.1:" + lines[0] + lines[1]), CancellationToken.None);
        line = new Line(socket);
        Task ignore = Listen();
        Map about = await Ask("Browser.getVersion", null, null);
        string version = System.Text.RegularExpressions.Regex.Match(Json.Text(about, "product") ?? "", @"/(\d+)").Groups[1].Value;
        Brand = version;
        await Ask("Browser.setDownloadBehavior", new Map { { "behavior", "deny" }, { "eventsEnabled", true } }, null);
        await Ask("Target.setDiscoverTargets", new Map { { "discover", true } }, null);
    }

    public async Task<Map> Ask(string method, Map with, string session)
    {
        int id = Interlocked.Increment(ref number);
        Map message = new Map { { "id", id }, { "method", method }, { "params", with ?? new Map() } };
        if (session != null) message["sessionId"] = session;
        TaskCompletionSource<Map> answer = new TaskCompletionSource<Map>();
        asked[id] = answer;
        if (gone) answer.TrySetResult(new Map { { "failed", "gone" } });
        await line.Send(message);
        return await answer.Task;
    }

    async Task Listen()
    {
        const string Frame = "{\"method\":\"Page.screencastFrame\",\"params\":{\"data\":\"";
        while (true)
        {
            string text = await line.Receive();
            if (text == null) break;
            try
            {
                string picture = null;
                if (text.StartsWith(Frame, StringComparison.Ordinal)) // long, so it is cut out before the rest is read
                {
                    int end = text.IndexOf('"', Frame.Length);
                    picture = text.Substring(Frame.Length, end - Frame.Length);
                    text = Frame + text.Substring(end);
                }
                Map message = Json.Read(text);
                object id;
                TaskCompletionSource<Map> waiting;
                if (message.TryGetValue("id", out id))
                {
                    if (asked.TryRemove(Convert.ToInt32(id), out waiting))
                    {
                        Map answer = Json.Get(message, "result") as Map ?? new Map { { "failed", Json.Text(message, "error", "message") } };
                        Task ignore = Task.Run(delegate { waiting.TrySetResult(answer); }); // not here: who waits may ask again at once
                    }
                    continue;
                }
                string method = Json.Text(message, "method"), session = Json.Text(message, "sessionId");
                Map with = Json.Get(message, "params") as Map;
                Page page;
                if (session != null && pages.TryGetValue(session, out page)) page.Heard(session, method, with, picture);
                else if (session == null) foreach (Page one in pages.Values) one.HeardAll(method, with);
            }
            catch (Exception e) { Log.Write(e); }
        }
        if (!isChrome)
        {
            Console.WriteLine("Microsoft Edge has ended. Start the helper again.");
            Environment.Exit(1);
        }
        gone = true;
        foreach (TaskCompletionSource<Map> waiting in asked.Values) waiting.TrySetResult(new Map { { "failed", "gone" } });
        foreach (Page page in pages.Values) page.Trouble("Chrome has ended.");
    }

    // Cookies, saved files and what these sites stored
    public async Task Forget(object[] sites)
    {
        await Ask("Storage.clearCookies", null, null);
        string page = Json.Text(await Ask("Target.createTarget", new Map { { "url", "about:blank" } }, null), "targetId");
        string session = Json.Text(await Ask("Target.attachToTarget", new Map { { "targetId", page }, { "flatten", true } }, null), "sessionId");
        await Ask("Network.clearBrowserCache", null, session);
        foreach (object site in sites) await Ask("Storage.clearDataForOrigin", new Map { { "origin", site }, { "storageTypes", "all" } }, session);
        await Ask("Target.closeTarget", new Map { { "targetId", page } }, null);
    }

    public void Add(string session, Page page) { pages[session] = page; }
    public void Remove(string session) { Page gone; if (session != null) pages.TryRemove(session, out gone); }
}

// A desktop of Windows that nobody sees. When a game locks its mouse, for example while you turn the camera, Chrome puts the real cursor
// in the middle of its hidden window. Windows only allows that to programs on the desktop you look at, so the Chrome for games starts here.
static class Backstage
{
    [DllImport("user32.dll", CharSet = CharSet.Unicode, SetLastError = true)] static extern IntPtr CreateDesktop(string name, IntPtr device, IntPtr mode, int flags, uint access, IntPtr security);
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
    static extern bool CreateProcess(string file, StringBuilder command, IntPtr a, IntPtr b, bool inherit, uint flags, IntPtr environment, string folder, ref Startup startup, out Started started);
    [DllImport("kernel32.dll")] static extern bool CloseHandle(IntPtr handle);
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    struct Startup
    {
        public int Size; public string Reserved, Desktop, Title; public int X, Y, W, H, CharsX, CharsY, Fill, Flags; public short Show, More;
        public IntPtr Reserved2, In, Out, Error;
    }
    [StructLayout(LayoutKind.Sequential)] struct Started { public IntPtr Process, Thread; public int ProcessId, ThreadId; }
    static IntPtr desktop; // it exists as long as this is open
    public static Process Start(string file, string with)
    {
        const string Name = "ColorOS17Games";
        if (desktop == IntPtr.Zero) desktop = CreateDesktop(Name, IntPtr.Zero, IntPtr.Zero, 0, 0x10000000, IntPtr.Zero);
        if (desktop == IntPtr.Zero) throw new System.ComponentModel.Win32Exception();
        Startup startup = new Startup { Desktop = Name };
        startup.Size = Marshal.SizeOf(typeof(Startup));
        Started started;
        if (!CreateProcess(file, new StringBuilder("\"" + file + "\" " + with), IntPtr.Zero, IntPtr.Zero, false, 0x08000000, IntPtr.Zero, null, ref startup, out started)) throw new System.ComponentModel.Win32Exception();
        Process process = Process.GetProcessById(started.ProcessId);
        IntPtr keep = process.Handle; // so HasExited still knows it later
        CloseHandle(started.Thread);
        CloseHandle(started.Process);
        return process;
    }
}

// Windows ends Edge when the helper ends, however that happens
static class Leash
{
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode)] static extern IntPtr CreateJobObject(IntPtr security, string name);
    [DllImport("kernel32.dll")] static extern bool SetInformationJobObject(IntPtr job, int kind, IntPtr info, uint length);
    [DllImport("kernel32.dll")] static extern bool AssignProcessToJobObject(IntPtr job, IntPtr process);
    [StructLayout(LayoutKind.Sequential)]
    struct Limits
    {
        public long ProcessTime, JobTime; public uint Flags; public UIntPtr Least, Most; public uint Processes; public UIntPtr Affinity; public uint Priority, Scheduling;
        public ulong R1, R2, R3, R4, R5, R6; public UIntPtr M1, M2, M3, M4;
    }
    static IntPtr job;
    public static void Tie(Process process)
    {
        job = CreateJobObject(IntPtr.Zero, null);
        Limits limits = new Limits { Flags = 0x2000 }; // KILL_ON_JOB_CLOSE
        int size = Marshal.SizeOf(typeof(Limits));
        IntPtr room = Marshal.AllocHGlobal(size);
        Marshal.StructureToPtr(limits, room, false);
        SetInformationJobObject(job, 9, room, (uint)size);
        Marshal.FreeHGlobal(room);
        AssignProcessToJobObject(job, process.Handle);
    }
}

// THE PHONE -----------------------------------------------------------
class Phone
{
    public readonly Line Line;
    public readonly Edge Edge;
    readonly Dictionary<int, Page> pages = new Dictionary<int, Page>(); // by the number the phone gave the tab
    string secret; // the cookies of all incognito tabs live here
    public double Volume = 1; // of the phone: 0 to 1
    public Phone(WebSocket socket, Edge edge) { Line = new Line(socket); Edge = edge; }

    public async Task Serve()
    {
        while (true)
        {
            string text = await Line.Receive();
            if (text == null) return;
            try { await Do(Json.Read(text)); }
            catch (Exception e) { Log.Write(e); }
        }
    }

    async Task Do(Map message)
    {
        string what = Json.Text(message, "t");
        int id = (int)Json.Number(message, "tab", -1);
        Page page;
        pages.TryGetValue(id, out page);
        if (what == "hello") await Line.Send(new Map { { "t", "hello" }, { "version", Program.Version }, { "games", true }, { "photos", true }, { "videos", true } });
        else if (what == "photo" || what == "video") { Task ignore = Task.Run(delegate { return Hand(message, what == "video"); }); }
        else if (what == "film") Film.Take(message);
        else if (what == "clear")
        {
            foreach (Page one in new List<Page>(pages.Values)) one.End();
            pages.Clear();
            await ForgetSecret();
            await Edge.Forget(Json.Get(message, "sites") as object[] ?? new object[0]);
        }
        else if (what == "open" && page == null)
        {
            if (Json.Yes(message, "secret") && secret == null)
                secret = Json.Text(await Edge.Ask("Target.createBrowserContext", new Map { { "disposeOnDetach", true } }, null), "browserContextId");
            Edge browser = Edge;
            if (Json.Yes(message, "game"))
            {
                string wrong = null;
                try { browser = await Edge.ForGame(); }
                catch (Exception e) { wrong = Log.Reason(e); }
                if (wrong != null) { await Line.Send(new Map { { "t", "trouble" }, { "tab", id }, { "text", wrong } }); return; }
            }
            pages[id] = page = new Page(this, id, message, browser);
            await page.Start(Json.Yes(message, "secret") ? secret : null);
        }
        else if (what == "close" && page != null)
        {
            page.End();
            pages.Remove(id);
        }
        else if (what == "secretend") await ForgetSecret();
        else if (what == "volume")
        {
            Volume = Math.Max(0, Math.Min(1, Json.Number(message, "level", 1)));
            foreach (Page one in pages.Values) one.Loud();
        }
        else if (page != null) page.Do(what, message);
    }

    // PHOTOS AND VIDEOS. Roblox puts every one it takes in a folder on this PC, but doesn't let scripts read it. The phone says when it took one,
    // and gets the part that its viewfinder showed. Only those of the last hour, and only from this folder.
    static readonly string Shots = Path.Combine(Environment.GetEnvironmentVariable("LocalAppData") ?? "", @"Roblox\tmp-capture-storage");
    const int Piece = 1 << 20;
    async Task Hand(Map message, bool film)
    {
        int id = (int)Json.Number(message, "id", 0) & 0xFFFF;
        try
        {
            byte[] file = film ? await Find(message, true, delegate(FileStream stream) { return Film.Cut(message, stream); }) : await Find(message, false, delegate(FileStream stream) { return Cut(message, stream); });
            if (!film)
            {
                byte[] all = new byte[file.Length + 4]; // "F", 0, number, the file
                all[0] = 70; all[2] = (byte)id; all[3] = (byte)(id >> 8);
                Buffer.BlockCopy(file, 0, all, 4, file.Length);
                await Line.Send(all, all.Length, WebSocketMessageType.Binary);
                return;
            }
            for (int at = 0; at < file.Length; at += Piece) // "V", 0, number, where this piece belongs, length of all, the piece
            {
                int length = Math.Min(Piece, file.Length - at);
                byte[] part = new byte[length + 12];
                part[0] = 86; part[2] = (byte)id; part[3] = (byte)(id >> 8);
                BitConverter.GetBytes(at).CopyTo(part, 4);
                BitConverter.GetBytes(file.Length).CopyTo(part, 8);
                Buffer.BlockCopy(file, at, part, 12, length);
                await Line.Send(part, part.Length, WebSocketMessageType.Binary);
            }
        }
        catch (Exception e)
        {
            Log.Write(e);
            Task ignore = Line.Send(new Map { { "t", "photo" }, { "id", id }, { "error", Log.Reason(e) } });
        }
    }
    // The first photo or video that Roblox began at that time, as soon as it is written
    static async Task<byte[]> Find(Map message, bool film, Func<FileStream, byte[]> work)
    {
        double at = Json.Number(message, "at", 0), now = (DateTime.UtcNow - new DateTime(1970, 1, 1)).TotalMilliseconds;
        if (!(at > now - 3600000 && at < now + 5000)) throw new Exception(film ? "The video is too old to save." : "The photo is too old to save.");
        DateTime from = new DateTime(1970, 1, 1).AddMilliseconds(at - 100), to = from.AddSeconds(10);
        for (int wait = 0; wait < 50; wait++, await Task.Delay(100)) // Roblox may still be writing it
        {
            List<FileInfo> files = new List<FileInfo>();
            if (Directory.Exists(Shots))
                foreach (FileInfo file in new DirectoryInfo(Shots).GetFiles("wob-*"))
                    if (file.CreationTimeUtc >= from && file.CreationTimeUtc <= to) files.Add(file);
            files.Sort(delegate(FileInfo a, FileInfo b) { return a.CreationTimeUtc.CompareTo(b.CreationTimeUtc); });
            foreach (FileInfo file in files)
            {
                try
                {
                    using (FileStream stream = new FileStream(file.FullName, FileMode.Open, FileAccess.Read, FileShare.Read))
                    {
                        byte[] start = new byte[8];
                        if (stream.Read(start, 0, 8) < 8) break;
                        if ((Encoding.ASCII.GetString(start, 4, 4) == "ftyp") != film) continue; // a photo during a video, or the other way round
                        stream.Position = 0;
                        return work(stream);
                    }
                }
                catch (IOException) { if (!film) break; } // not finished yet. While Roblox writes one it can't be opened, so nobody knows what it is
                catch (ArgumentException) { break; }
            }
        }
        throw new Exception(film ? "Roblox's video was not found on this PC." : "Roblox's picture was not found on this PC.");
    }
    static byte[] Cut(Map message, FileStream stream)
    {
        using (Bitmap whole = new Bitmap(stream))
        {
            int x = Part(message, "x", 0, whole.Width - 1, whole.Width), y = Part(message, "y", 0, whole.Height - 1, whole.Height);
            int w = Part(message, "w", 1, whole.Width - x, whole.Width), h = Part(message, "h", 1, whole.Height - y, whole.Height);
            using (Bitmap cut = whole.Clone(new Rectangle(x, y, w, h), PixelFormat.Format24bppRgb))
            using (MemoryStream png = new MemoryStream())
            {
                cut.Save(png, ImageFormat.Png);
                return png.ToArray();
            }
        }
    }
    public static int Part(Map message, string name, int least, int most, int all)
    {
        return (int)Math.Max(least, Math.Min(most, Math.Round(Json.Number(message, name, 0) * all)));
    }

    async Task ForgetSecret()
    {
        string old = secret;
        secret = null;
        if (old != null) await Edge.Ask("Target.disposeBrowserContext", new Map { { "browserContextId", old } }, null);
    }

    public void End()
    {
        foreach (Page page in pages.Values) page.End();
        pages.Clear();
        Film.Clear();
        Task ignore = ForgetSecret();
    }
}

// VIDEOS --------------------------------------------------------------
// Windows itself cuts them: https://learn.microsoft.com/uwp/api/windows.media.transcoding.mediatranscoder
static class Film
{
    static readonly string Room = Path.Combine(Path.GetTempPath(), "ColorOS17Videos"); // nothing stays here
    static int number;
    public static string Last; // the video that the phone sent to play
    static string NewFile()
    {
        Directory.CreateDirectory(Room);
        return Path.Combine(Room, Process.GetCurrentProcess().Id + "_" + Interlocked.Increment(ref number) + ".mp4");
    }
    static void Drop(string file) { try { if (file != null) File.Delete(file); } catch (IOException) { } catch (UnauthorizedAccessException) { } }
    public static void Clear() { try { foreach (string file in Directory.GetFiles(Room)) Drop(file); } catch (IOException) { } }

    static T Wait<T>(Windows.Foundation.IAsyncOperation<T> work)
    {
        while (work.Status == Windows.Foundation.AsyncStatus.Started) Thread.Sleep(5);
        return work.GetResults();
    }
    // The part of the video that the viewfinder showed: length of a small picture of it, that picture, the video
    public static byte[] Cut(Map message, FileStream stream)
    {
        string whole = NewFile(), part = NewFile();
        try
        {
            using (FileStream copy = File.Create(whole)) stream.CopyTo(copy); // Roblox may throw its own away meanwhile
            File.Create(part).Close();
            Windows.Storage.StorageFile from = Wait(Windows.Storage.StorageFile.GetFileFromPathAsync(whole)), to = Wait(Windows.Storage.StorageFile.GetFileFromPathAsync(part));
            Windows.Media.MediaProperties.MediaEncodingProfile look = Wait(Windows.Media.MediaProperties.MediaEncodingProfile.CreateFromFileAsync(from));
            int width = (int)look.Video.Width, height = (int)look.Video.Height;
            int x = Phone.Part(message, "x", 0, width - 16, width), y = Phone.Part(message, "y", 0, height - 16, height);
            int w = Phone.Part(message, "w", 16, width - x, width) & ~1, h = Phone.Part(message, "h", 16, height - y, height) & ~1; // the format wants even sides
            look.Video.Width = (uint)w;
            look.Video.Height = (uint)h;
            look.Video.Bitrate = (uint)Math.Max(3000000, Math.Min(12000000, w * h * 12));
            Windows.Media.Effects.VideoTransformEffectDefinition cut = new Windows.Media.Effects.VideoTransformEffectDefinition();
            cut.CropRectangle = new Windows.Foundation.Rect(x, y, w, h);
            cut.OutputSize = new Windows.Foundation.Size(w, h);
            Windows.Media.Transcoding.MediaTranscoder maker = new Windows.Media.Transcoding.MediaTranscoder { HardwareAccelerationEnabled = true };
            maker.AddVideoEffect(cut.ActivatableClassId, true, cut.Properties);
            Windows.Media.Transcoding.PrepareTranscodeResult ready = Wait(maker.PrepareFileTranscodeAsync(from, to, look));
            if (!ready.CanTranscode) throw new Exception("Windows can't cut this video: " + ready.FailureReason);
            Windows.Foundation.IAsyncActionWithProgress<double> work = ready.TranscodeAsync();
            while (work.Status == Windows.Foundation.AsyncStatus.Started) Thread.Sleep(5);
            work.GetResults();
            byte[] small = Picture(to, w, h), film = File.ReadAllBytes(part), all = new byte[4 + small.Length + film.Length];
            BitConverter.GetBytes(small.Length).CopyTo(all, 0);
            small.CopyTo(all, 4);
            film.CopyTo(all, 4 + small.Length);
            return all;
        }
        finally { Drop(whole); Drop(part); }
    }
    static byte[] Picture(Windows.Storage.StorageFile film, int w, int h) // the first picture, as a JPEG
    {
        Windows.Media.Editing.MediaComposition all = new Windows.Media.Editing.MediaComposition();
        all.Clips.Add(Wait(Windows.Media.Editing.MediaClip.CreateFromFileAsync(film)));
        using (Windows.Graphics.Imaging.ImageStream seen = Wait(all.GetThumbnailAsync(TimeSpan.Zero, w, h, Windows.Media.Editing.VideoFramePrecision.NearestFrame)))
        using (Windows.Storage.Streams.DataReader read = new Windows.Storage.Streams.DataReader(seen))
        {
            Wait(read.LoadAsync((uint)seen.Size));
            byte[] bytes = new byte[read.UnconsumedBufferLength];
            read.ReadBytes(bytes);
            using (Bitmap picture = new Bitmap(new MemoryStream(bytes)))
            using (MemoryStream jpeg = new MemoryStream())
            {
                picture.Save(jpeg, ImageFormat.Jpeg);
                return jpeg.ToArray();
            }
        }
    }

    // A saved video comes from the phone in pieces, to be played: Roblox can't play files. at = 0 begins a new one
    public static void Take(Map message)
    {
        byte[] piece = Convert.FromBase64String(Json.Text(message, "data") ?? "");
        if (Json.Number(message, "at", -1) == 0) { Clear(); Last = NewFile(); }
        if (Last == null) return;
        using (FileStream file = new FileStream(Last, FileMode.Append)) file.Write(piece, 0, piece.Length);
    }
}

// ONE PAGE ------------------------------------------------------------
class Page
{
    readonly Phone phone;
    readonly Edge edge;
    readonly int id;
    string target, session, main, error;
    readonly bool game; // sent as it is: keys and mouse instead of touches, and none of the scripts below
    int width, height;
    double scale;
    bool desktop, dark, loading, ended, shown = true;

    // Runs in every page, in a world of its own that the page can't see: tells when a text field wants the keyboard.
    // Like on Android a page can't open it by itself, only after a touch.
    const string Watch = @"(() => {
        const takes = e => e && (e.isContentEditable || e.tagName == 'TEXTAREA' || e.tagName == 'INPUT' && !/^(button|checkbox|radio|submit|reset|file|image|color|range|hidden|date|time|month|week|datetime-local)$/.test(e.type));
        const tell = e => phoneTyping(JSON.stringify({ on: true, text: e.isContentEditable ? e.innerText : e.value, secret: e.type == 'password', lines: e.tagName != 'INPUT' }));
        let field = null;
        const look = event => {
            const e = event.composedPath()[0];
            const box = takes(e) ? e : e && e.closest && e.closest('[contenteditable=""""],[contenteditable=true]');
            if (!box || !navigator.userActivation.isActive) return;
            field = box;
            try { box.setSelectionRange(box.value.length, box.value.length) } catch (x) { }
            tell(box);
        };
        addEventListener('focusin', look, true);
        addEventListener('click', e => { if (takes(e.composedPath()[0])) look(e) }, true);
        addEventListener('focusout', e => { if (field) { field = null; phoneTyping('{""on"":false}') } }, true);
    })()";

    // Runs in every page before its own scripts: what the page sets as volume counts, times the volume of the phone.
    // The page itself only sees its own number, so its volume slider doesn't jump.
    const string Loudness = @"(() => {
        let level = 1;
        const media = HTMLMediaElement.prototype, real = Object.getOwnPropertyDescriptor(media, 'volume'), play = media.play, connect = AudioNode.prototype.connect, disconnect = AudioNode.prototype.disconnect;
        const wanted = new WeakMap(), mixed = new WeakSet(), ends = new WeakMap(); // mixed: goes through WebAudio, which has a volume of its own
        let known = [];
        const keep = thing => { if (!known.some(k => k.deref() == thing)) { known = known.filter(k => k.deref()); known.push(new WeakRef(thing)); } };
        const set = thing => {
            if (thing instanceof AudioNode) thing.gain.value = level;
            else real.set.call(thing, (wanted.has(thing) ? wanted.get(thing) : 1) * (mixed.has(thing) ? 1 : level));
        };
        const meet = thing => { if (thing instanceof HTMLMediaElement) { if (!wanted.has(thing)) wanted.set(thing, real.get.call(thing)); keep(thing); set(thing); } };
        Object.defineProperty(media, 'volume', { configurable: true, enumerable: true,
            get() { return wanted.has(this) ? wanted.get(this) : real.get.call(this); },
            set(value) { real.set.call(this, value); wanted.set(this, +value); keep(this); set(this); } }); // the first one complains about wrong values
        media.play = function play_() { meet(this); return play.call(this); };
        for (const name of ['loadstart', 'play']) document.addEventListener(name, e => meet(e.target), true);
        AudioNode.prototype.connect = function (to, ...rest) {
            if (this instanceof MediaElementAudioSourceNode && !mixed.has(this.mediaElement)) { mixed.add(this.mediaElement); meet(this.mediaElement); }
            if (!(to instanceof AudioDestinationNode) || to.context instanceof OfflineAudioContext) return connect.call(this, to, ...rest);
            if (!ends.has(to)) { const end = new GainNode(to.context); connect.call(end, to); ends.set(to, end); keep(end); set(end); }
            connect.call(this, ends.get(to), ...rest);
            return to;
        };
        AudioNode.prototype.disconnect = function (to, ...rest) { return arguments.length ? disconnect.call(this, ends.get(to) || to, ...rest) : disconnect.call(this); };
        Object.defineProperty(window, '__phoneVolume', { value: value => { level = value; known.forEach(k => { const thing = k.deref(); if (thing) set(thing); }); } });
    })()";

    public Page(Phone phone, int id, Map how, Edge browser)
    {
        this.phone = phone;
        this.id = id;
        edge = browser;
        game = Json.Yes(how, "game");
        desktop = Json.Yes(how, "desktop");
        dark = Json.Yes(how, "dark");
        Size(how);
        first = Json.Text(how, "url");
        film = Json.Yes(how, "film") ? Film.Last : null;
    }
    string first, film; // film: a video file to play instead of an address

    void Size(Map how)
    {
        width = (int)Math.Max(100, Math.Min(2000, Json.Number(how, "w", 360)));
        height = (int)Math.Max(100, Math.Min(4000, Json.Number(how, "h", 690)));
        scale = Math.Max(0.2, Math.Min(3, Json.Number(how, "scale", 1)));
    }

    Task<Map> Ask(string method, Map with = null) { return edge.Ask(method, with, session); }

    public async Task Start(string context)
    {
        Map make = new Map { { "url", "about:blank" }, { "width", width }, { "height", height }, { "newWindow", true } };
        if (context != null) make["browserContextId"] = context;
        target = Json.Text(await edge.Ask("Target.createTarget", make, null), "targetId");
        if (game)
        {
            Task painter = Paint();
            await Take();
            Go(first);
            return;
        }
        session = Json.Text(await edge.Ask("Target.attachToTarget", new Map { { "targetId", target }, { "flatten", true } }, null), "sessionId");
        edge.Add(session, this);
        Task ignore = Paint();
        Map tree = await Ask("Page.getFrameTree");
        main = Json.Text(tree, "frameTree", "frame", "id");
        // Nothing here waits for the other: Edge does them in this order
        Listen(session);
        Ask("Emulation.setTouchEmulationEnabled", new Map { { "enabled", true }, { "maxTouchPoints", 5 } });
        string system = desktop ? "Windows NT 10.0; Win64; x64" : "Linux; Android 10; K", chrome = "Chrome/" + edge.Brand + ".0.0.0";
        Ask("Emulation.setUserAgentOverride", new Map {
            { "userAgent", "Mozilla/5.0 (" + system + ") AppleWebKit/537.36 (KHTML, like Gecko) " + chrome + (desktop ? "" : " Mobile") + " Safari/537.36" + (desktop ? " Edg/" : " EdgA/") + edge.Brand + ".0.0.0" },
            { "platform", desktop ? "Win32" : "Linux armv81" },
        });
        Ask("Runtime.addBinding", new Map { { "name", "phoneTyping" }, { "executionContextName", "phone" } });
        Ask("Page.addScriptToEvaluateOnNewDocument", new Map { { "source", Watch }, { "worldName", "phone" } });
        Look();
        await Fit();
        if (film != null) Ask("Page.navigate", new Map { { "url", new Uri(film).AbsoluteUri } });
        else Go(first);
    }

    // A game: the page as it is, and the tab it opens for the game takes its place
    readonly List<string> before = new List<string>(); // the pages under it
    async Task Take()
    {
        string at = Json.Text(await edge.Ask("Target.attachToTarget", new Map { { "targetId", target }, { "flatten", true } }, null), "sessionId");
        if (at == null) return;
        if (session != null) Ask("Page.stopScreencast");
        session = at;
        edge.Add(session, this);
        await Ask("Page.enable");
        main = Json.Text(await Ask("Page.getFrameTree"), "frameTree", "frame", "id");
        Look();
        Ask("Emulation.setFocusEmulationEnabled", new Map { { "enabled", true } }); // like the window in front
        await Fit();
        Tell();
    }
    async void Follow(string tab, bool back)
    {
        try
        {
            LetGo();
            if (!back) before.Add(target);
            target = tab;
            await Take();
        }
        catch (Exception e) { Log.Write(e); }
    }
    public void Trouble(string text) { if (!ended) phone.Line.Send(new Map { { "t", "trouble" }, { "tab", id }, { "text", text } }); }

    readonly Dictionary<string, Map> held = new Dictionary<string, Map>(); // the keys that are down
    void Press(Map with)
    {
        string code = Json.Text(with, "code"), key = Json.Text(with, "key");
        if (string.IsNullOrEmpty(code) || key == null) return;
        bool down = Json.Yes(with, "down");
        Map press = new Map { { "key", key }, { "code", code }, { "windowsVirtualKeyCode", (int)Json.Number(with, "vk", 0) } };
        lock (held)
        {
            if (down) held[code] = press;
            else if (!held.Remove(code)) return;
        }
        Send(press, down);
    }
    void Send(Map press, bool down)
    {
        Map message = new Map(press);
        string key = (string)press["key"];
        string text = key == "Enter" ? "\r" : key.Length == 1 ? key : null;
        message["type"] = !down ? "keyUp" : text != null ? "keyDown" : "rawKeyDown";
        if (down && text != null) message["text"] = text;
        Ask("Input.dispatchKeyEvent", message);
    }
    void LetGo()
    {
        List<Map> all;
        lock (held) { all = new List<Map>(held.Values); held.Clear(); }
        foreach (Map press in all) Send(press, false);
    }
    void Mouse(Map with)
    {
        string kind = Json.Text(with, "kind"), button = Json.Text(with, "button") ?? "none";
        if (kind != "mousePressed" && kind != "mouseReleased" && kind != "mouseMoved") return;
        int buttons = (int)Json.Number(with, "buttons", 0); // all that are down: 1 left, 2 right
        Ask("Input.dispatchMouseEvent", new Map {
            { "type", kind }, { "x", Json.Number(with, "x", 0) }, { "y", Json.Number(with, "y", 0) }, { "button", button }, { "buttons", buttons }, { "clickCount", kind == "mouseMoved" ? 0 : 1 },
        });
    }

    // VOLUME. Embedded pages of other sites are programs of their own in Edge, each with its own session.
    readonly ConcurrentDictionary<string, string> worlds = new ConcurrentDictionary<string, string>(); // all places where scripts run: session and number -> session
    void Listen(string where)
    {
        edge.Ask("Page.enable", null, where);
        edge.Ask("Page.addScriptToEvaluateOnNewDocument", new Map { { "source", Loudness } }, where);
        edge.Ask("Runtime.enable", null, where);
        edge.Ask("Target.setAutoAttach", new Map { { "autoAttach", true }, { "waitForDebuggerOnStart", true }, { "flatten", true }, { "filter", new object[] { new Map { { "type", "iframe" } } } } }, where);
    }
    public void Loud() { foreach (string world in worlds.Keys) Loud(world); }
    void Loud(string world)
    {
        string where;
        if (!worlds.TryGetValue(world, out where)) return;
        string level = phone.Volume.ToString("0.#####", System.Globalization.CultureInfo.InvariantCulture);
        edge.Ask("Runtime.evaluate", new Map { { "expression", "window.__phoneVolume && __phoneVolume(" + level + ")" }, { "contextId", int.Parse(world.Substring(world.IndexOf(' ') + 1)) } }, where);
    }
    // Returns whether that was all there is to do
    bool HeardWorld(string where, string what, Map with)
    {
        string gone;
        if (what == "Runtime.executionContextCreated")
        {
            if (Json.Get(with, "context", "auxData", "isDefault") as bool? != true) return true;
            string world = where + " " + Json.Get(with, "context", "id");
            worlds[world] = where;
            Loud(world);
        }
        else if (what == "Runtime.executionContextDestroyed") worlds.TryRemove(where + " " + Json.Get(with, "executionContextId"), out gone);
        else if (what == "Runtime.executionContextsCleared") Forget(where);
        else if (what == "Target.attachedToTarget")
        {
            string child = Json.Text(with, "sessionId");
            edge.Add(child, this);
            Listen(child);
            edge.Ask("Runtime.runIfWaitingForDebugger", null, child);
        }
        else if (what == "Target.detachedFromTarget")
        {
            Forget(Json.Text(with, "sessionId"));
            edge.Remove(Json.Text(with, "sessionId"));
        }
        else return where != session;
        return true;
    }
    void Forget(string where)
    {
        string gone;
        foreach (KeyValuePair<string, string> world in worlds) if (world.Value == where) worlds.TryRemove(world.Key, out gone);
    }

    void Look() // pages that have a dark version use it when the phone is dark
    {
        Ask("Emulation.setEmulatedMedia", new Map { { "features", new object[] { new Map { { "name", "prefers-color-scheme" }, { "value", dark ? "dark" : "light" } } } } });
    }
    async Task Fit()
    {
        await Ask("Emulation.setDeviceMetricsOverride", new Map { { "width", width }, { "height", height }, { "deviceScaleFactor", scale }, { "mobile", !desktop } });
        if (shown) Cast();
    }
    void Cast()
    {
        Ask("Page.stopScreencast");
        Ask("Page.startScreencast", new Map { { "format", "jpeg" }, { "quality", game ? 80 : 90 }, { "maxWidth", (int)Math.Ceiling(width * scale) }, { "maxHeight", (int)Math.Ceiling(height * scale) }, { "everyNthFrame", 1 } });
    }

    async void Go(string url)
    {
        try
        {
            Uri place;
            if (!Uri.TryCreate(url, UriKind.Absolute, out place) || place.Scheme != "http" && place.Scheme != "https") return; // no files of this PC
            error = null;
            Map answer = await Ask("Page.navigate", new Map { { "url", url } });
            string wrong = Json.Text(answer, "errorText");
            if (wrong != null && wrong != "net::ERR_ABORTED") { error = wrong; loading = false; Tell(); }
        }
        catch (Exception e) { Log.Write(e); }
    }

    // What the phone wants
    public async void Do(string what, Map with)
    {
        try
        {
            if (what == "got") { Interlocked.Decrement(ref away); wake.Release(); }
            else if (what == "go") Go(Json.Text(with, "url"));
            else if (what == "touch") Touch(with);
            else if (what == "key" && game) Press(with);
            else if (what == "mouse" && game) Mouse(with);
            else if (what == "wheel")
                Ask("Input.dispatchMouseEvent", new Map { { "type", "mouseWheel" }, { "x", Json.Number(with, "x", 0) }, { "y", Json.Number(with, "y", 0) }, { "deltaX", 0 }, { "deltaY", Json.Number(with, "by", 0) } });
            else if (what == "type")
            {
                for (int n = (int)Math.Min(2000, Json.Number(with, "back", 0)); n > 0; n--) Key("Backspace", 8, null);
                string text = Json.Text(with, "text");
                if (!string.IsNullOrEmpty(text)) Ask("Input.insertText", new Map { { "text", text } });
            }
            else if (what == "enter") Key("Enter", 13, "\r");
            else if (what == "blur") Ask("Runtime.evaluate", new Map { { "expression", "document.activeElement && document.activeElement.blur()" } });
            else if (what == "reload") { error = null; Ask("Page.reload"); }
            else if (what == "stop") Ask("Page.stopLoading");
            else if (what == "travel")
            {
                Map now = await Ask("Page.getNavigationHistory");
                if (before.Count > 0 && Json.Number(now, "currentIndex", 0) <= 0) { edge.Ask("Target.closeTarget", new Map { { "targetId", target } }, null); return; } // out of the game
                object[] list = Json.Get(now, "entries") as object[];
                int at = (int)Json.Number(now, "currentIndex", 0) + (int)Json.Number(with, "by", 0);
                if (list != null && at >= 0 && at < list.Length) Ask("Page.navigateToHistoryEntry", new Map { { "entryId", Json.Get(list[at] as Map, "id") } });
            }
            else if (what == "find")
            {
                string words = Json.Write(Json.Text(with, "text") ?? "");
                Ask("Runtime.evaluate", new Map { { "expression", "window.find(" + words + ", false, " + (Json.Yes(with, "back") ? "true" : "false") + ", true)" } });
            }
            else if (what == "size") { Size(with); await Fit(); }
            else if (what == "look") { dark = Json.Yes(with, "dark"); Look(); }
            else if (what == "show")
            {
                shown = Json.Yes(with, "on");
                if (!shown) LetGo();
                if (shown) { lock (door) seen = null; Interlocked.Exchange(ref away, 0); Cast(); }
                else
                {
                    Ask("Page.stopScreencast"); // like on Android, videos pause when you leave
                    if (!game) Ask("Runtime.evaluate", new Map { { "expression", "document.querySelectorAll('video,audio').forEach(v => v.pause())" } });
                }
            }
        }
        catch (Exception e) { Log.Write(e); }
    }

    void Touch(Map with)
    {
        string kind = Json.Text(with, "kind");
        object[] points = kind == "touchStart" || kind == "touchMove" ? new object[] { new Map { { "x", Json.Number(with, "x", 0) }, { "y", Json.Number(with, "y", 0) } } } : new object[0];
        if (kind == "touchStart" || kind == "touchMove" || kind == "touchEnd" || kind == "touchCancel") Ask("Input.dispatchTouchEvent", new Map { { "type", kind }, { "touchPoints", points } });
    }
    void Key(string name, int code, string text)
    {
        Map press = new Map { { "type", text == null ? "rawKeyDown" : "keyDown" }, { "key", name }, { "code", name }, { "windowsVirtualKeyCode", code } };
        if (text != null) press["text"] = text;
        Ask("Input.dispatchKeyEvent", press);
        Ask("Input.dispatchKeyEvent", new Map { { "type", "keyUp" }, { "key", name }, { "code", name }, { "windowsVirtualKeyCode", code } });
    }

    // What Edge says about this page
    public void Heard(string where, string what, Map with, string picture)
    {
        if (game ? where != session : HeardWorld(where, what, with)) return;
        if (what == "Page.screencastFrame")
        {
            Ask("Page.screencastFrameAck", new Map { { "sessionId", Json.Get(with, "sessionId") } });
            Interlocked.Exchange(ref fresh, picture);
            wake.Release();
        }
        else if (what == "Page.frameNavigated" && Json.Get(with, "frame", "parentId") == null)
        {
            error = Json.Text(with, "frame", "unreachableUrl") != null ? error ?? "net::ERR_FAILED" : null;
            phone.Line.Send(new Map { { "t", "typing" }, { "tab", id }, { "on", false } });
            Tell();
        }
        else if (what == "Page.navigatedWithinDocument" && Json.Text(with, "frameId") == main) Tell();
        else if ((what == "Page.frameStartedLoading" || what == "Page.frameStoppedLoading") && Json.Text(with, "frameId") == main)
        {
            loading = what == "Page.frameStartedLoading";
            Tell();
        }
        else if (what == "Runtime.bindingCalled" && Json.Text(with, "name") == "phoneTyping")
        {
            Map say = Json.Read(Json.Text(with, "payload"));
            say["t"] = "typing"; say["tab"] = id;
            phone.Line.Send(say);
        }
        else if (what == "Page.javascriptDialogOpening")
        {
            string kind = Json.Text(with, "type");
            Ask("Page.handleJavaScriptDialog", new Map { { "accept", kind == "alert" || kind == "beforeunload" } });
            if (kind != "beforeunload") phone.Line.Send(new Map { { "t", "says" }, { "tab", id }, { "text", Json.Text(with, "message") } });
        }
    }
    public void HeardAll(string what, Map with)
    {
        Map info = Json.Get(with, "targetInfo") as Map;
        if (what == "Target.targetInfoChanged" && Json.Text(info, "targetId") == target) Tell();
        else if ((what == "Target.targetCreated" || what == "Target.targetInfoChanged") && target != null && Json.Text(info, "openerId") == target && Json.Text(info, "type") == "page")
        {
            if (game)
            {
                string fresh = Json.Text(info, "targetId");
                if (what == "Target.targetCreated") Follow(fresh, false);
                return;
            }
            string url = Json.Text(info, "url"); // the page wants a new tab: the phone opens it
            if (string.IsNullOrEmpty(url) || url == "about:blank") return;
            edge.Ask("Target.closeTarget", new Map { { "targetId", Json.Text(info, "targetId") } }, null);
            if (url.StartsWith("http")) phone.Line.Send(new Map { { "t", "newtab" }, { "tab", id }, { "url", url } });
        }
        else if (game && what == "Target.targetDestroyed" && Json.Text(with, "targetId") == target && before.Count > 0 && !ended) // the game closed its tab: back to the page under it
        {
            string under = before[before.Count - 1];
            before.RemoveAt(before.Count - 1);
            lock (held) held.Clear();
            Follow(under, true);
        }
        else if (what == "Browser.downloadWillBegin" && Json.Text(with, "frameId") == main)
            phone.Line.Send(new Map { { "t", "file" }, { "tab", id }, { "url", Json.Text(with, "url") }, { "name", Json.Text(with, "suggestedFilename") } });
    }

    // Address, title and the way back. Asked for again if something happened meanwhile, so the last answer is always the newest.
    int tells;
    async void Tell()
    {
        try
        {
            if (Interlocked.Increment(ref tells) > 1) return;
            int seen;
            do
            {
                seen = tells;
                Map now = await Ask("Page.getNavigationHistory");
                List<object> list = new List<object>();
                int at = (int)Json.Number(now, "currentIndex", 0), blank = 0;
                object[] entries = Json.Get(now, "entries") as object[] ?? new object[0];
                foreach (object one in entries)
                {
                    Map entry = one as Map;
                    string url = Json.Text(entry, "userTypedURL"), real = Json.Text(entry, "url");
                    if (real == "about:blank") { blank++; continue; } // where every page starts
                    list.Add(new Map { { "Url", real.StartsWith("chrome-error:") ? url : real }, { "Title", Json.Text(entry, "title") } });
                }
                if (!ended && list.Count > 0)
                    await phone.Line.Send(new Map { { "t", "state" }, { "tab", id }, { "at", Math.Max(1, at + 1 - blank) }, { "list", list }, { "loading", loading }, { "error", error }, { "under", before.Count > 0 } });
            } while (Interlocked.CompareExchange(ref tells, 0, seen) != seen);
        }
        catch (Exception e) { Log.Write(e); }
    }

    // PICTURES: Edge gives a JPEG whenever the page looks different. Only the rows that changed go to the phone, as plain RGBA.
    // At most two are on their way: if the phone is slow it gets fewer pictures, never old ones.
    string fresh;
    int away;
    byte[] seen, next, packet;
    int seenW, seenH;
    readonly object door = new object();
    readonly SemaphoreSlim wake = new SemaphoreSlim(0);

    async Task Paint()
    {
        while (!ended)
        {
            await wake.WaitAsync();
            if (ended || Thread.VolatileRead(ref away) >= 2) continue;
            string jpeg = Interlocked.Exchange(ref fresh, null);
            if (jpeg == null) continue;
            try
            {
                int length;
                lock (door) length = Pack(Convert.FromBase64String(jpeg));
                if (length == 0) continue;
                Interlocked.Increment(ref away);
                await phone.Line.Send(packet, length, WebSocketMessageType.Binary);
            }
            catch (Exception e) { Log.Write(e); }
        }
    }

    // Packet: "P", 0, tab u16, width u16, height u16, count u16, 0 u16, then for each piece: y u16, rows u16, and after them all rows
    unsafe int Pack(byte[] jpeg)
    {
        int w, h;
        using (Bitmap picture = new Bitmap(new MemoryStream(jpeg)))
        {
            w = picture.Width; h = picture.Height;
            int size = w * h * 4;
            if (next == null || next.Length != size) next = new byte[size];
            BitmapData bits = picture.LockBits(new Rectangle(0, 0, w, h), ImageLockMode.ReadOnly, PixelFormat.Format24bppRgb);
            try
            {
                fixed (byte* start = next)
                    for (int y = 0; y < h; y++)
                    {
                        byte* from = (byte*)bits.Scan0 + y * bits.Stride;
                        uint* to = (uint*)start + y * w;
                        for (int x = 0; x < w; x++, from += 3) to[x] = 0xFF000000u | (uint)from[0] << 16 | (uint)from[1] << 8 | from[2];
                    }
            }
            finally { picture.UnlockBits(bits); }
        }
        const int Step = 16;
        bool all = seen == null || seenW != w || seenH != h;
        List<int> pieces = new List<int>(); // y, rows, y, rows, ...
        for (int y = 0; y < h; y += Step)
        {
            int rows = Math.Min(Step, h - y);
            if (!all && Same(seen, next, y * w * 4, rows * w * 4)) continue;
            if (pieces.Count > 0 && pieces[pieces.Count - 2] + pieces[pieces.Count - 1] == y) pieces[pieces.Count - 1] += rows;
            else { pieces.Add(y); pieces.Add(rows); }
        }
        if (pieces.Count == 0) return 0;
        int head = 12 + pieces.Count * 2, total = head;
        for (int i = 1; i < pieces.Count; i += 2) total += pieces[i] * w * 4;
        if (packet == null || packet.Length < total) packet = new byte[total];
        packet[0] = 80; packet[1] = 0;
        Put(2, id); Put(4, w); Put(6, h); Put(8, pieces.Count / 2); Put(10, 0);
        int at = head;
        for (int i = 0; i < pieces.Count; i += 2)
        {
            Put(12 + i * 2, pieces[i]); Put(14 + i * 2, pieces[i + 1]);
            Buffer.BlockCopy(next, pieces[i] * w * 4, packet, at, pieces[i + 1] * w * 4);
            at += pieces[i + 1] * w * 4;
        }
        byte[] old = seen;
        seen = next; next = old; seenW = w; seenH = h;
        return total;
    }
    void Put(int at, int value) { packet[at] = (byte)value; packet[at + 1] = (byte)(value >> 8); }
    static unsafe bool Same(byte[] a, byte[] b, int from, int length)
    {
        fixed (byte* pa = a, pb = b)
        {
            long* x = (long*)(pa + from), y = (long*)(pb + from);
            for (int n = length / 8; n > 0; n--) if (*x++ != *y++) return false;
            return length % 8 == 0 || *(int*)x == *(int*)y;
        }
    }

    public void End()
    {
        ended = true;
        wake.Release();
        foreach (string where in worlds.Values) edge.Remove(where);
        edge.Remove(session);
        if (target != null) edge.Ask("Target.closeTarget", new Map { { "targetId", target } }, null);
        foreach (string under in before) edge.Ask("Target.closeTarget", new Map { { "targetId", under } }, null);
        if (game) edge.GameEnded();
    }
}
