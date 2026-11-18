using System; using System.Reflection; using System.Linq; using System.Collections;
class P {
  const BindingFlags F = BindingFlags.Public|BindingFlags.NonPublic|BindingFlags.Static|BindingFlags.Instance;
  static void Dump(object o, int d) {
    if (o == null || d > 3) return;
    Console.WriteLine(new string(' ', d*2) + "<" + o.GetType().Name + ">");
    foreach (var p in o.GetType().GetProperties()) {
      object v; try { v = p.GetValue(o, null); } catch { continue; }
      Console.WriteLine(new string(' ', d*2+2) + p.Name + " = " + v);
      if (v is IEnumerable && !(v is string)) foreach (var x in (IEnumerable)v) Dump(x, d+2);
      else if (v != null && v.GetType().Namespace != null && v.GetType().Namespace.StartsWith("Firaxis")) Dump(v, d+2);
    }
  }
  [STAThread] static int Main(string[] a) {
    try {
      var asm = Assembly.LoadFrom("NexusBuddy2.2.exe");
      var form = Activator.CreateInstance(asm.GetType("NexusBuddy.NexusBuddyApplicationForm"));
      var t = form.GetType();
      var hnd = ((System.Windows.Forms.Form)form).Handle;
      object r = null;
      r = t.GetMethod("openFileAction", F).Invoke(form, new object[]{ a[1] });
      Console.WriteLine("opened="+r);
      var files = (IList)t.GetField("openTempFiles", F).GetValue(form);
      var gf = r ?? files[files.Count-1];
      Console.WriteLine("files="+files.Count+" "+gf);
      foreach (var p in gf.GetType().GetProperties()) { try { var v=p.GetValue(gf,null); Console.WriteLine(" "+p.Name+" = "+(v is ICollection ? "count "+((ICollection)v).Count : v)); } catch {} }
      if (a[0] == "mat") {
        foreach (var mat in (IEnumerable)gf.GetType().GetProperty("Materials").GetValue(gf, null)) Dump(mat, 0);
      }
      if (a[0] == "nb2") {
        var ex = asm.GetType("NexusBuddy.FileOps.NB2Exporter");
        ex.GetMethod("exportAllModelsToNB2", F).Invoke(null, new object[]{ gf });
      }
      if (a[0] == "ow") {
        object ctx = null;
        foreach (var f in t.GetFields(F)) if (f.FieldType.Name == "GrannyContext") ctx = f.GetValue(f.IsStatic ? null : form);
        if (ctx == null) foreach (var ty in asm.GetTypes()) { foreach (var f in ty.GetFields(F)) if (f.FieldType.Name.Contains("Context")) Console.WriteLine("F "+ty.Name+"."+f.Name+" : "+f.FieldType.FullName+" static="+f.IsStatic); foreach (var p in ty.GetProperties(F)) if (p.PropertyType.Name.Contains("Context")) Console.WriteLine("P "+ty.Name+"."+p.Name+" : "+p.PropertyType.FullName); }
        if (ctx == null) ctx = Activator.CreateInstance(Assembly.LoadFrom("Firaxis.Framework.Granny.dll").GetType("Firaxis.Framework.Granny.GrannyContext")); Console.WriteLine("ctx="+ctx);
        var fn = (string)gf.GetType().GetProperty("Filename").GetValue(gf, null);
        foreach (var p in System.Diagnostics.Process.GetCurrentProcess().Modules) {}
        try { using (var h = System.IO.File.Open(fn, System.IO.FileMode.Open, System.IO.FileAccess.ReadWrite, System.IO.FileShare.None)) Console.WriteLine("temp not locked before overwrite"); } catch (Exception e) { Console.WriteLine("temp locked before overwrite: "+e.Message); }
        asm.GetType("NexusBuddy.FileOps.BR2Importer").GetMethod("overwriteMeshes", F).Invoke(null, new object[]{ gf, a[2], ctx, 0, false });
        t.GetMethod("saveAsAction", F).Invoke(form, new object[]{ gf, a[3] });
        Console.WriteLine("saved "+a[3]);
      }
      if (a[0] == "fbx") {
        var im = asm.GetType("NexusBuddy.FileOps.FBXImporter");
        im.GetMethod("ImportFBXFile", F).Invoke(null, new object[]{ a[2], a[3], a[1] });
      }
      return 0;
    } catch (Exception e) { while (e != null) { Console.WriteLine(e.GetType().FullName+": "+e.Message+"\n"+e.StackTrace); e = e.InnerException; } return 1; }
  }
}
