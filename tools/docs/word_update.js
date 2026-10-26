// Abre un .docx con Word (enlace tardio: no depende de la biblioteca de tipos de Office), actualiza
// la tabla de contenido, las listas de tablas y figuras y los campos, guarda y exporta a PDF.
// Uso: cscript //nologo tools\docs\word_update.js <entrada.docx> <salida.pdf>
var args = WScript.Arguments;
if (args.length < 2) { WScript.Echo("uso: word_update.js entrada.docx salida.pdf"); WScript.Quit(2); }
var word = null, doc = null, code = 0;
try {
  word = new ActiveXObject("Word.Application");
  word.Visible = false;
  word.DisplayAlerts = 0;
  doc = word.Documents.Open(args(0), false, false, false);
  for (var pass = 0; pass < 2; pass++) {
    for (var i = 1; i <= doc.TablesOfContents.Count; i++) { doc.TablesOfContents.Item(i).Update(); }
    doc.Fields.Update();
    for (var s = 1; s <= doc.Sections.Count; s++) {
      var headers = doc.Sections.Item(s).Headers;
      for (var h = 1; h <= headers.Count; h++) { headers.Item(h).Range.Fields.Update(); }
    }
  }
  doc.Save();
  // 17 = wdExportFormatPDF, OpenAfterExport false, 0 = wdExportOptimizeForPrint, 0 = wdExportAllDocument,
  // From 1 To 1 (no se usan), 0 = wdExportDocumentContent, IncludeDocProps, KeepIRM,
  // 1 = wdExportCreateHeadingBookmarks, DocStructureTags, BitmapMissingFonts, UseISO19005_1 false.
  doc.ExportAsFixedFormat(args(1), 17, false, 0, 0, 1, 1, 0, true, true, 1, true, true, false);
  WScript.Echo("pdf: OK paginas=" + doc.ComputeStatistics(2) + " indices=" + doc.TablesOfContents.Count);
} catch (e) {
  WScript.Echo("pdf: FAIL " + e.message);
  code = 1;
} finally {
  try { if (doc) { doc.Close(false); } } catch (e2) {}
  try { if (word) { word.Quit(0); } } catch (e3) {}
}
WScript.Quit(code);
