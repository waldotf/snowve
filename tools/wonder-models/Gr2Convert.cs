// Headless driver for Deliverator's Nexus Buddy 2 importer; no GUI is shown.
using System;
using System.IO;
using System.Reflection;
using System.Globalization;
using System.Threading;
using System.Linq;
using NexusBuddy.GrannyWrappers;
using System.Windows.Forms;
using NexusBuddy;
using Firaxis.Framework;
using Firaxis.Framework.Granny;

class Gr2Convert
{
    [STAThread]
    static int Main(string[] args)
    {
        Thread.CurrentThread.CurrentCulture=CultureInfo.InvariantCulture;
        try
        {
            Console.WriteLine("Initializing Nexus Buddy conversion context");
            using (var form=new NexusBuddyApplicationForm())
            {
                var context=Context.Get<GrannyContext>();
                string gsd=Path.GetFullPath(Path.Combine(AppDomain.CurrentDomain.BaseDirectory,"../../../../vanilla/wondermodels_stringdatabase.gsd"));
                if(File.Exists(gsd) && !(args.Length>0 && args[0]=="--inspect-contained")) { context.LoadStringDatabase(gsd); Console.WriteLine("Loaded wonder strings"); }
                if(args.Length==1 && args[0]=="--probe")
                {
                    Console.WriteLine("READY: "+form.modelTemplateFilename);
                    return 0;
                }
                if(args.Length==2 && (args[0]=="--inspect" || args[0]=="--inspect-contained"))
                {
                    var source=context.LoadGrannyFile(Path.GetFullPath(args[1]));
                    Console.WriteLine("MODELS="+source.Models.Count+" MESHES="+source.Meshes.Count);
                    foreach(var model in source.Models)
                    {
                        Console.WriteLine("MODEL "+model.Name+" bones="+model.Skeleton.Bones.Count);
                        foreach(var bone in model.Skeleton.Bones)
                            Console.WriteLine(" BONE "+bone.Name+" parent="+bone.ParentIndex);
                        foreach(var mesh in model.MeshBindings)
                        {
                            var info=new GrannyMeshWrapper(mesh).getMeshInfo();
                            Console.WriteLine(" MESH "+info.name+" verts="+info.vertices.Count+" tris="+info.triangles.Count);
                            for(int k=0;k<3;k++) Console.WriteLine(" BOUND "+k+" "+info.vertices.Min(v=>v.position[k])+" "+info.vertices.Max(v=>v.position[k]));
                            foreach(var mat in mesh.MaterialBindings) Console.WriteLine(" MATERIAL "+mat.Name+" shader="+mat.ShaderSet);
                        }
                    }
                    return 0;
                }
                if(args.Length==5 && args[0]=="--wonder")
                {
                    string output=Path.GetFullPath(args[4]);
                    if(File.Exists(output)) throw new IOException("Refusing to overwrite "+output);
                    var file=form.openFileAsTempFileCopy(Path.GetFullPath(args[1]),"skirmwonder");
                    file.Filename=output;
                    var importerType=typeof(NexusBuddyApplicationForm).Assembly.GetType("NexusBuddy.FileOps.BR2Importer",true);
                    var overwrite=importerType.GetMethod("overwriteMeshes");
                    ((RadioButton)typeof(NexusBuddyApplicationForm).GetField("useSceneTemplateRadioButton",BindingFlags.NonPublic|BindingFlags.Instance).GetValue(form)).Checked=true;
                    foreach(string state in new[]{"Hagia_Sophia","HBHagia_Sophia"})
                    {
                        int index=file.Models.FindIndex(m=>m.Name==state);
                        if(index<0) throw new Exception("Required wonder state absent: "+state);
                        string br2=Path.GetFullPath(args[state.StartsWith("HB")?3:2]);
                        overwrite.Invoke(null,new object[]{file,br2,context,index});
                        file=NexusBuddyApplicationForm.loadedFile;
                    }
                    NexusBuddyApplicationForm.loadedFile=file;
                    var material=form.GetMaterialFromTemplateFile("BuildingShader");
                    if(material==null) throw new Exception("No building shader template");
                    material.Name="SkirmWonderAtlas";
                    var textures=material.FindParameterSet("BuildingTextures");
                    textures.SetParameterValue("Diffuse","SkirmWonder_Diffuse.dds");
                    textures.SetParameterValue("BuildingSREF","SkirmWonder_SREF.dds");
                    textures.SetParameterValue("Irradiance","Unit_Irradiance.dds");
                    file.AddMaterialReference(material);
                    foreach(var model in file.Models.Where(m=>m.Name!="TreeCut"))
                        foreach(var mesh in model.MeshBindings)
                        {
                            foreach(var old in mesh.MaterialBindings.ToArray()) mesh.RemoveMaterialBinding(old);
                            mesh.MaterialBindings.Clear();
                            mesh.AddMaterialBinding(material);
                        }
                    var bound=file.Models.SelectMany(m=>m.MeshBindings).SelectMany(m=>m.MaterialBindings).ToList();
                    foreach(var old in file.Materials.ToArray())
                        if(!bound.Any(m=>m.Name==old.Name)) file.RemoveMaterial(old);
                    form.saveAsAction(file,output,false);
                    var verified=context.LoadGrannyFile(output);
                    if(verified.Models.Count!=3) throw new Exception("Wonder state count changed");
                    foreach(var model in verified.Models)
                    {
                        var info=new GrannyMeshWrapper(model.MeshBindings[0]).getMeshInfo();
                        Console.WriteLine("VERIFIED "+model.Name+" triangles="+info.triangles.Count+" shader="+model.MeshBindings[0].MaterialBindings[0].ShaderSet);
                        if(model.Name!="TreeCut" && model.MeshBindings[0].MaterialBindings[0].FindParameterSet("BuildingTextures").GetParameterValue("Diffuse").ToString()!="SkirmWonder_Diffuse.dds")
                            throw new Exception("Diffuse binding mismatch");
                    }
                    return 0;
                }
                if(args.Length!=2) throw new ArgumentException("Expected input.br2 output.gr2");
                Type importer=typeof(NexusBuddyApplicationForm).Assembly.GetType("NexusBuddy.FileOps.BR2Importer",true);
                importer.GetMethod("importBR2").Invoke(null,new object[]{Path.GetFullPath(args[0]),Path.GetFullPath(args[1]),context});
                var imported=context.LoadGrannyFile(Path.GetFullPath(args[1]));
                Console.WriteLine("Converted: models="+imported.Models.Count+" meshes="+imported.Meshes.Count);
            }
            return 0;
        }
        catch(Exception ex)
        {
            Console.Error.WriteLine(ex.ToString());
            return 1;
        }
    }
}
