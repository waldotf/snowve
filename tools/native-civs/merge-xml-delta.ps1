param(
    [Parameter(Mandatory=$true)][string]$Before,
    [Parameter(Mandatory=$true)][string]$After,
    [Parameter(Mandatory=$true)][string]$Target
)
$ErrorActionPreference = 'Stop'
Add-Type -ReferencedAssemblies System.Xml.dll,System.dll,System.Core.dll -TypeDefinition @'
using System;
using System.Xml;
using System.Collections.Generic;
public static class CivXmlDelta {
    static XmlDocument Read(string path) { var d = new XmlDocument(); d.Load(path); return d; }
    static Dictionary<string, List<XmlElement>> Rows(XmlDocument d) {
        var result = new Dictionary<string, List<XmlElement>>();
        foreach (XmlNode t in d.DocumentElement.ChildNodes) foreach (XmlNode r in t.ChildNodes) {
            var e = r as XmlElement; if (e == null) continue;
            string key = t.Name + "|" + e.OuterXml;
            if (!result.ContainsKey(key)) result[key] = new List<XmlElement>();
            result[key].Add(e);
        }
        return result;
    }
    public static string Apply(string before, string after, string target) {
        var b = Rows(Read(before)); var a = Rows(Read(after)); var d = Read(target); var current = Rows(d);
        int removed=0, added=0;
        foreach (var pair in b) {
            int n = pair.Value.Count - (a.ContainsKey(pair.Key) ? a[pair.Key].Count : 0);
            for (int i=0; i<n; i++) {
                if (!current.ContainsKey(pair.Key) || current[pair.Key].Count == 0) throw new Exception("Expected old row missing: " + pair.Key);
                var row = current[pair.Key][0]; row.ParentNode.RemoveChild(row); current[pair.Key].RemoveAt(0); removed++;
            }
        }
        foreach (var pair in a) {
            int n = pair.Value.Count - (b.ContainsKey(pair.Key) ? b[pair.Key].Count : 0);
            for (int i=0; i<n; i++) {
                var row=pair.Value[i]; XmlElement table=null;
                foreach (XmlNode t in d.DocumentElement.ChildNodes) if (t is XmlElement && t.Name==row.ParentNode.Name) table=(XmlElement)t;
                if (table==null) { table=d.CreateElement(row.ParentNode.Name); d.DocumentElement.AppendChild(table); }
                table.AppendChild(d.ImportNode(row,true)); added++;
            }
        }
        d.Save(target); return removed + " removed, " + added + " added rows";
    }
}
'@
[CivXmlDelta]::Apply((Resolve-Path -LiteralPath $Before).Path, (Resolve-Path -LiteralPath $After).Path, (Resolve-Path -LiteralPath $Target).Path)
