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
                if(args.Length==6 && args[0]=="--landmark-wonder")
                {
                    // Template: the Mausoleum of Halicarnassus (DLC wonder with ground decals):
                    // models HB_Ground, HB_Halicarnassus, Tree_Cutter, Ground, Halicarnassus.
                    // Only the two building models are replaced; the ground quads stay and get
                    // this wonder's decal textures (args: template constructed.br2 hb.br2 name out).
                    string output=Path.GetFullPath(args[5]);
                    string name=args[4];
                    if(File.Exists(output)) throw new IOException("Refusing to overwrite "+output);
                    var file=form.openFileAsTempFileCopy(Path.GetFullPath(args[1]),"skirmwonder");
                    file.Filename=output;
                    var importerType=typeof(NexusBuddyApplicationForm).Assembly.GetType("NexusBuddy.FileOps.BR2Importer",true);
                    var overwrite=importerType.GetMethod("overwriteMeshes");
                    ((RadioButton)typeof(NexusBuddyApplicationForm).GetField("useSceneTemplateRadioButton",BindingFlags.NonPublic|BindingFlags.Instance).GetValue(form)).Checked=true;
                    foreach(string state in new[]{"Halicarnassus","HB_Halicarnassus"})
                    {
                        int index=file.Models.FindIndex(m=>m.Name==state);
                        if(index<0) throw new Exception("Required wonder state absent: "+state);
                        overwrite.Invoke(null,new object[]{file,Path.GetFullPath(args[state.StartsWith("HB")?3:2]),context,index});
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
                    // Like the template wonder: environment maps for the specular terms (base game textures).
                    textures.SetParameterValue("SpecSharp","Unit_Environment_Sharp.dds");
                    textures.SetParameterValue("SpecSoft","Unit_Environment_Dull.dds");
                    file.AddMaterialReference(material);
                    foreach(var model in file.Models.Where(m=>m.Name=="Halicarnassus"||m.Name=="HB_Halicarnassus"))
                        foreach(var mesh in model.MeshBindings)
                        {
                            foreach(var old in mesh.MaterialBindings.ToArray()) mesh.RemoveMaterialBinding(old);
                            mesh.MaterialBindings.Clear();
                            mesh.AddMaterialBinding(material);
                        }
                    // Ground decals: keep the template's LandmarkShader materials, swap textures.
                    foreach(var pair in new[]{new[]{"Ground","_Ground.dds"},new[]{"HB_Ground","_GroundHB.dds"}})
                    {
                        var ground=file.Models.First(m=>m.Name==pair[0]).MeshBindings[0].MaterialBindings[0];
                        var set=ground.FindParameterSet("LandmarkShaderTextures");
                        set.SetParameterValue("BaseTextureMap","Skirm_"+name+pair[1]);
                        set.SetParameterValue("SpecTextureMap","SkirmWonder_GroundSREF.dds");
                        set.SetParameterValue("HeightTextureMap","SkirmWonder_GroundHeight.dds");
                    }
                    var bound=file.Models.SelectMany(m=>m.MeshBindings).SelectMany(m=>m.MaterialBindings).ToList();
                    foreach(var old in file.Materials.ToArray())
                        if(!bound.Any(m=>m.Name==old.Name)) file.RemoveMaterial(old);
                    form.saveAsAction(file,output,false);
                    var verified=context.LoadGrannyFile(output);
                    if(verified.Models.Count!=5) throw new Exception("Wonder model count changed");
                    foreach(var model in verified.Models)
                    {
                        var mat=model.MeshBindings[0].MaterialBindings[0];
                        var info=new GrannyMeshWrapper(model.MeshBindings[0]).getMeshInfo();
                        string tex=Texture(mat,"BuildingTextures","Diffuse")??Texture(mat,"LandmarkShaderTextures","BaseTextureMap");
                        Console.WriteLine("VERIFIED "+model.Name+" triangles="+info.triangles.Count+" shader="+mat.ShaderSet+" texture="+tex);
                    }
                    return 0;
                }
                if(args.Length==2 && args[0]=="--materials")
                {
                    // Every texture parameter of every bound material (to check wrapper lists).
                    var sets=new[]{
                        new[]{"BuildingTextures","Diffuse","Irradiance","BuildingSREF","SpecSharp","SpecSoft","ColorCorrection","DistanceFogRamp","FOWBaseLayer","FOWColorKey","FOWMask"},
                        new[]{"LandmarkShaderTextures","BaseTextureMap","HeightTextureMap","SpecTextureMap"},
                        new[]{"UnitShaderTextures","BaseTextureMap","SREFMap","IrradianceCubeMap","EnvironmentCubeMap","DullEnvironmentCubeMap","DistanceFogRamp"},
                        new[]{"MaskMap","Mask"},new[]{"TransparencyMap","Transparency"}};
                    var file=context.LoadGrannyFile(Path.GetFullPath(args[1]));
                    foreach(var model in file.Models)
                    foreach(var mesh in model.MeshBindings)
                    foreach(var mat in mesh.MaterialBindings)
                    {
                        Console.WriteLine("MODEL "+model.Name+" MATERIAL "+mat.Name+" shader="+mat.ShaderSet);
                        foreach(var set in sets)
                            for(int i=1;i<set.Length;i++)
                            {
                                string v=Texture(mat,set[0],set[i]);
                                if(v!=null) Console.WriteLine("  "+set[0]+"."+set[i]+" = "+v);
                            }
                    }
                    return 0;
                }
                if(args.Length==3 && args[0]=="--export-obj")
                {
                    ExportObj(context.LoadGrannyFile(Path.GetFullPath(args[1])),Path.GetFullPath(args[2]));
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

    static string J(string s){ return (s??"").Replace("\\","\\\\").Replace("\"","\\\""); }

    static string Clean(string s){ return new string((s??"unnamed").Select(c=>char.IsLetterOrDigit(c)||c=='_'||c=='-'?c:'_').ToArray()); }

    static string Texture(IGrannyMaterial mat,string set,string param)
    {
        try { var p=mat.FindParameterSet(set); if(p==null) return null; var v=p.GetParameterValue(param); return v==null?null:v.ToString(); }
        catch { return null; }
    }

    // Writes every mesh of a GR2 as OBJ (positions as stored, all triangle groups with their
    // material) plus materials.json with shader and texture names. For kitbashing Firaxis parts.
    static unsafe void ExportObj(IGrannyFile file,string outDir)
    {
        Directory.CreateDirectory(outDir);
        var inv=CultureInfo.InvariantCulture;
        var json=new System.Text.StringBuilder("[\n");
        int meshNo=0;
        foreach(var model in file.Models)
        foreach(var mesh in model.MeshBindings)
        {
            var w=new GrannyMeshWrapper(mesh);
            var info=w.getMeshInfo();
            int topo=*(int*)w.getPrimaryTopologyPtr();
            int groupCount=*(int*)(topo+0); int groups=*(int*)(topo+4);
            var idx=new System.Collections.Generic.List<int>();
            int n16=w.getNumIndices16(), n32=w.getNumIndices();
            if(n16>0) for(int i=0;i<n16;i++) idx.Add(*(ushort*)(*(int*)(topo+20)+i*2));
            else for(int i=0;i<n32;i++) idx.Add(*(int*)(*(int*)(topo+12)+i*4));
            string stem=(meshNo++).ToString("00")+"_"+Clean(model.Name)+"__"+Clean(info.name);
            using(var o=new StreamWriter(Path.Combine(outDir,stem+".obj")))
            {
                o.WriteLine("# "+model.Name+" / "+info.name+" bones: "+string.Join(",",info.boneBindings));
                foreach(var v in info.vertices) o.WriteLine(string.Format(inv,"v {0} {1} {2}",v.position[0],v.position[1],v.position[2]));
                foreach(var v in info.vertices) o.WriteLine(v.uv==null?"vt 0 0":string.Format(inv,"vt {0} {1}",v.uv[0],1-v.uv[1]));
                foreach(var v in info.vertices) o.WriteLine(v.normal==null?"vn 0 0 1":string.Format(inv,"vn {0} {1} {2}",v.normal[0],v.normal[1],v.normal[2]));
                for(int g=0;g<groupCount;g++)
                {
                    int matIndex=*(int*)(groups+g*12), first=*(int*)(groups+g*12+4), count=*(int*)(groups+g*12+8);
                    o.WriteLine("usemtl m"+matIndex);
                    for(int t=first;t<first+count;t++)
                    {
                        int a=idx[t*3]+1,b=idx[t*3+1]+1,c=idx[t*3+2]+1;
                        o.WriteLine("f "+a+"/"+a+"/"+a+" "+b+"/"+b+"/"+b+" "+c+"/"+c+"/"+c);
                    }
                }
            }
            json.Append("  {\"obj\": \""+stem+".obj\", \"model\": \""+J(model.Name)+"\", \"mesh\": \""+J(info.name)+"\", \"materials\": [");
            for(int m=0;m<mesh.MaterialBindings.Count;m++)
            {
                var mat=mesh.MaterialBindings[m];
                string diffuse=Texture(mat,"BuildingTextures","Diffuse")??Texture(mat,"LandmarkShaderTextures","BaseTextureMap")??Texture(mat,"UnitShaderTextures","BaseTextureMap");
                string sref=Texture(mat,"BuildingTextures","BuildingSREF")??Texture(mat,"UnitShaderTextures","SREFMap")??Texture(mat,"LandmarkShaderTextures","SpecTextureMap");
                json.Append((m>0?", ":"")+"{\"name\": \""+J(mat.Name)+"\", \"shader\": \""+J(mat.ShaderSet)+"\", \"diffuse\": \""+J(diffuse)+"\", \"sref\": \""+J(sref)+"\"}");
            }
            json.Append("]},\n");
            Console.WriteLine("EXPORTED "+stem+" verts="+info.vertices.Count+" groups="+groupCount);
        }
        if(json.Length>2) json.Length-=2;
        json.Append("\n]\n");
        File.WriteAllText(Path.Combine(outDir,"materials.json"),json.ToString());
    }
}
