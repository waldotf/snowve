param([Parameter(Mandatory=$true)][string]$Source,[Parameter(Mandatory=$true)][string]$Target)
$ErrorActionPreference='Stop'
Add-Type -ReferencedAssemblies System.Xml.dll,System.dll,System.Core.dll -TypeDefinition @'
using System;
using System.IO;
using System.Xml;
using System.Text;
using System.Text.RegularExpressions;
using System.Collections.Generic;
public static class ReleaseXmlRows {
  class Edit { public int At, Length; public string Text; }
  static XmlDocument Load(string text) { var d=new XmlDocument(); d.LoadXml(text); return d; }
  static List<XmlElement> Elements(XmlNode n) { var r=new List<XmlElement>(); foreach(XmlNode c in n.ChildNodes) if(c is XmlElement)r.Add((XmlElement)c); return r; }
  static string Key(string table, XmlElement row) { return table+"|"+row.OuterXml; }
  static Dictionary<string,List<XmlElement>> Rows(XmlDocument d) {
    var r=new Dictionary<string,List<XmlElement>>();
    foreach(var t in Elements(d.DocumentElement))foreach(var e in Elements(t)) {
      string k=Key(t.Name,e); if(!r.ContainsKey(k))r[k]=new List<XmlElement>(); r[k].Add(e);
    } return r;
  }
  public static string Sync(string source,string target) {
    string wanted=File.ReadAllText(source),original=File.ReadAllText(target);
    var a=Load(wanted); var b=Load(original); var desired=Rows(a);
    var remaining=new Dictionary<string,int>(); foreach(var p in desired)remaining[p.Key]=p.Value.Count;
    int body=original.IndexOf('>',original.IndexOf("<GameData"))+1;
    int bodyEnd=original.LastIndexOf("</GameData>");
    if(body<1||bodyEnd<body)throw new Exception("GameData not found");
    string pattern=@"<!--[\s\S]*?-->|<(?<tag>[A-Za-z_]\w*)\b[^>]*?(?:/\s*>|>[\s\S]*?</\k<tag>\s*>)";
    var matches=Regex.Matches(original.Substring(body,bodyEnd-body),pattern);
    var tables=Elements(b.DocumentElement); int ti=0,removed=0,added=0;
    var ends=new Dictionary<string,int>();var edits=new List<Edit>();
    foreach(Match tm in matches) {
      if(!tm.Groups["tag"].Success)continue;
      if(ti>=tables.Count)throw new Exception("Extra table token");var table=tables[ti++];
      if(table.Name!=tm.Groups["tag"].Value)throw new Exception("Table token mismatch");
      int start=body+tm.Index;int content=tm.Value.IndexOf('>')+1;
      int close=tm.Value.LastIndexOf("</"+table.Name);
      if(close<content)throw new Exception("Unsupported empty table: "+table.Name);
      if(table.Name!="Table")ends[table.Name]=start+close;
      var entries=Elements(table);int ei=0;
      foreach(Match em in Regex.Matches(tm.Value.Substring(content,close-content),pattern)) {
        if(!em.Groups["tag"].Success)continue;
        if(ei>=entries.Count)throw new Exception("Extra row token");var row=entries[ei++];
        if(row.Name!=em.Groups["tag"].Value)throw new Exception("Row token mismatch");
        string k=Key(table.Name,row);
        if(remaining.ContainsKey(k)&&remaining[k]>0)remaining[k]--;
        else { edits.Add(new Edit{At=start+content+em.Index,Length=em.Length,Text=""});removed++; }
      }
      if(ei!=entries.Count)throw new Exception("Missing row token");
    }
    if(ti!=tables.Count)throw new Exception("Missing table token");
    var additions=new Dictionary<string,StringBuilder>();
    foreach(var table in Elements(a.DocumentElement))foreach(var row in Elements(table)) {
      string k=Key(table.Name,row);if(remaining[k]<=0)continue;remaining[k]--;
      if(!additions.ContainsKey(table.Name))additions[table.Name]=new StringBuilder();
      additions[table.Name].Append("  ").Append(row.OuterXml).Append("\r\n");added++;
    }
    foreach(var p in additions) {
      if(ends.ContainsKey(p.Key))edits.Add(new Edit{At=ends[p.Key],Length=0,Text=p.Value.ToString()});
      else edits.Add(new Edit{At=bodyEnd,Length=0,Text="<"+p.Key+">\r\n"+p.Value+"</"+p.Key+">\r\n"});
    }
    edits.Sort((x,y)=>y.At.CompareTo(x.At));var output=new StringBuilder(original);
    foreach(var e in edits) {output.Remove(e.At,e.Length);output.Insert(e.At,e.Text);}
    string result=output.ToString();var actual=Rows(Load(result));
    if(actual.Count!=desired.Count)throw new Exception("Result row-set mismatch");
    foreach(var p in desired)if(!actual.ContainsKey(p.Key)||actual[p.Key].Count!=p.Value.Count)throw new Exception("Result row mismatch: "+p.Key.Substring(0,Math.Min(p.Key.Length,120)));
    byte[] bytes=File.ReadAllBytes(target);bool bom=bytes.Length>2&&bytes[0]==239&&bytes[1]==187&&bytes[2]==191;
    File.WriteAllText(target,result,new UTF8Encoding(bom));
    return removed+" removed, "+added+" added; semantic equality checked; unrelated text preserved";
  }
}
'@
[ReleaseXmlRows]::Sync((Resolve-Path -LiteralPath $Source).Path,(Resolve-Path -LiteralPath $Target).Path)
