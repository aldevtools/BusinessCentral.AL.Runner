// An insert by a page or by an XmlPort import whose OnBeforeInsertEvent (SB) or OnAfterInsertEvent (SA) subscriber calls a
// procedure on Rec (P), a codeunit that calls it (CP) or Codeunit.Run on Rec (RP). The expected values are BC's: a page insert
// keeps the blank xRec, an XmlPort insert has Rec at the call. Main reads 0 in all of them.
codeunit 50145 "XN Uc Subs"
{
    [EventSubscriber(ObjectType::Table, Database::"XN Uc Row", OnBeforeInsertEvent, '', false, false)]
    local procedure Before(var Rec: Record "XN Uc Row"; RunTrigger: Boolean)
    var Mode: Codeunit "XN Uc Mode"; Via: Codeunit "XN Uc Via";
    begin
        if not Mode.At('SB') then exit;
        Rec.Serial += 100;
        case Mode.How() of 'P': Rec.Proc(); 'CP': Via.Proc(Rec); 'RP': Codeunit.Run(Codeunit::"XN Uc Run", Rec); end;
    end;
    [EventSubscriber(ObjectType::Table, Database::"XN Uc Row", OnAfterInsertEvent, '', false, false)]
    local procedure After(var Rec: Record "XN Uc Row"; RunTrigger: Boolean)
    var Mode: Codeunit "XN Uc Mode"; Via: Codeunit "XN Uc Via";
    begin
        if not Mode.At('SA') then exit;
        Rec.Serial += 100;
        case Mode.How() of 'P': Rec.Proc(); 'CP': Via.Proc(Rec); 'RP': Codeunit.Run(Codeunit::"XN Uc Run", Rec); end;
    end;
}
codeunit 50146 "XN Uc Run"
{
    TableNo = "XN Uc Row";
    trigger OnRun() begin Rec.Proc(); end;
}
page 50145 "XN Uc Early"
{
    PageType = Card; SourceTable = "XN Uc Row";
    layout { area(Content) { field(Id; Rec.Id) { ApplicationArea = All; } field(Serial; Rec.Serial) { ApplicationArea = All; } } }
}
xmlport 50145 "XN Uc Port"
{
    Direction = Import; Format = Xml;
    schema { textelement(Root) { tableelement(Row; "XN Uc Row") { fieldelement(Id; Row.Id) { } fieldelement(Serial; Row.Serial) { } } } }
}
table 50145 "XN Uc Blob Row"
{
    TableType = Temporary;
    fields { field(1; Id; Integer) { } field(2; Data; Blob) { } }
}
codeunit 50147 "XN Uc Sub Do"
{
    procedure Go(Form: Text)
    var Card: TestPage "XN Uc Card"; Early: TestPage "XN Uc Early"; Blob: Record "XN Uc Blob Row"; OutS: OutStream; InS: InStream;
    begin
        case Form of
            'Page': begin Card.OpenNew(); Card.Id.SetValue(1); Card.Serial.SetValue(42); Card.Close(); end;
            'Early': begin Early.OpenNew(); Early.Id.SetValue(1); Early.Serial.SetValue(42); Early.Close(); end;
            'Port': begin
                Blob.Data.CreateOutStream(OutS);
                OutS.WriteText('<Root><Row><Id>1</Id><Serial>42</Serial></Row></Root>');
                Blob.Data.CreateInStream(InS);
                Xmlport.Import(Xmlport::"XN Uc Port", InS);
            end;
        end;
    end;
}
// The page and the XmlPort rows stand apart, so that no flagged read before them flags them.
codeunit 50148 "XN Uc Page Sub Tests"
{
    Subtype = Test;
    [Test] procedure Page_SB_P() begin Check('Page', 'SB', 'P', '0;'); end;
    [Test] procedure Page_SB_CP() begin Check('Page', 'SB', 'CP', '0;'); end;
    [Test] procedure Page_SB_RP() begin Check('Page', 'SB', 'RP', '0;'); end;
    [Test] procedure Page_SA_P() begin Check('Page', 'SA', 'P', '0;'); end;
    [Test] procedure Page_SA_CP() begin Check('Page', 'SA', 'CP', '0;'); end;
    [Test] procedure Page_SA_RP() begin Check('Page', 'SA', 'RP', '0;'); end;
    [Test] procedure Early_SB_P() begin Check('Early', 'SB', 'P', '0;'); end;
    [Test] procedure Early_SB_CP() begin Check('Early', 'SB', 'CP', '0;'); end;
    [Test] procedure Early_SB_RP() begin Check('Early', 'SB', 'RP', '0;'); end;
    [Test] procedure Early_SA_P() begin Check('Early', 'SA', 'P', '0;'); end;
    [Test] procedure Early_SA_CP() begin Check('Early', 'SA', 'CP', '0;'); end;
    [Test] procedure Early_SA_RP() begin Check('Early', 'SA', 'RP', '0;'); end;
    local procedure Check(Form: Text; T: Text; R: Text; Expected: Text)
    var Mode: Codeunit "XN Uc Mode"; Doer: Codeunit "XN Uc Sub Do"; Row: Record "XN Uc Row"; Got: Text;
    begin
        Row.DeleteAll();
        Mode.Start(T, R, false);
        Doer.Go(Form);
        Got := Mode.Take();
        if Got <> Expected then Error('GOT %1', Got);
    end;
}
codeunit 50149 "XN Uc Port Sub Tests"
{
    Subtype = Test;
    [Test] procedure Port_SB_P() begin Check('Port', 'SB', 'P', '42;'); end;
    [Test] procedure Port_SB_CP() begin Check('Port', 'SB', 'CP', '42;'); end;
    [Test] procedure Port_SB_RP() begin Check('Port', 'SB', 'RP', '42;'); end;
    [Test] procedure Port_SA_P() begin Check('Port', 'SA', 'P', '42;'); end;
    [Test] procedure Port_SA_CP() begin Check('Port', 'SA', 'CP', '42;'); end;
    [Test] procedure Port_SA_RP() begin Check('Port', 'SA', 'RP', '42;'); end;
    local procedure Check(Form: Text; T: Text; R: Text; Expected: Text)
    var Mode: Codeunit "XN Uc Mode"; Doer: Codeunit "XN Uc Sub Do"; Row: Record "XN Uc Row"; Got: Text;
    begin
        Row.DeleteAll();
        Mode.Start(T, R, false);
        Doer.Go(Form);
        Got := Mode.Take();
        if Got <> Expected then Error('GOT %1', Got);
    end;
}
