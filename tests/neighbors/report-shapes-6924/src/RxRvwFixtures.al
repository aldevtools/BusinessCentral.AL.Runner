// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-report-data-items
// Scope: in-scope
// Fixtures used: used by test codeunits 96896 (RXRvwBodyTests.Codeunit.al) and 96897 (RXRvwRaiseTests.Codeunit.al); Word layouts and one RDLC layout of reports/html-email-body (RxRvw*.docx, RxRvw*.rdl)
// Facts: the reports, tables and helper of the review round of the rgba cells of the e-mail body (al-runner issue 10585). Tables RX Rvw Row
//   (Id, Txt, Alt) and RX Rvw Kid (Id, Ref, Ref2, Txt); enums RX Rvw Form, Temp, Stored and Rec (96891 - 96894) that name the cell matrix;
//   codeunit RX Rvw Lib (96895); 21 reports, every one with its own layout file (the BC 29 compiler reads a file once):
//   - RX Rvw PC / Fan Legacy and Render: the trees of RxTreeFixtures.al (one item inside one, one with an item on RX Rvw Kid linked by
//     Ref = field(Id) and an item on Integer), DefaultLayout = Word + WordLayout (Legacy) or DefaultRenderingLayout (Render);
//   - the same trees with an item trigger (OnAfterGetRecord) or a column on a variable in the child, the line, the head;
//   - other links of the item on RX Rvw Kid: Ref2 = field(Alt), the key of RX Rvw Kid, a link that matches no row (Ref = field(Alt)),
//     a link to the top item from the second level (DataItemLinkReference); a fan of three items on Integer; a fan of seven mixed items;
//   - RX Rvw Fan Render with a second layout in the rendering section (Word, RDLC);
//   - RX Rvw Decl, Decl Trigger and Decl Var: one data item, WordLayout and RDLCLayout with DefaultLayout = Word (RXD Decl Word),
//     without and with an item trigger or a column on a variable.
//   Each Word layout has only static text: rgba(1,2,3,1), rgba(4,5,6,0.5), rgba(7, 8, 9, 1.0) and rgb(1, 2, 3) (the static texts of RX Word Rgba).
// BC versions: 27 - 29

// local object: the rows the reports read; the data item links vary over its fields.
table 96862 "RX Rvw Row"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } field(2; Txt; Text[50]) { } field(3; Alt; Integer) { } field(4; Cnt; Integer) { FieldClass = FlowField; CalcFormula = count("RX Rvw Kid" where(Ref = field(Id))); } }
    keys { key(PK; Id) { Clustered = true; } }
}

// local object: the rows the reports read; the data item links vary over its fields.
table 96863 "RX Rvw Kid"
{
    DataClassification = SystemMetadata;
    fields { field(1; Id; Integer) { } field(2; Ref; Integer) { } field(3; Ref2; Integer) { } field(4; Txt; Text[50]) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

// local object: names a number of the cell matrix (Run of RX Rvw Body Tests), so the tests read without the table.
enum 96891 "RX Rvw Form"
{
    Extensible = false;
    value(0; UsedPlain) { }
    value(1; Statement) { }
    value(2; StatementRecord) { }
    value(3; UsedRecord) { }
}

// local object: names a number of the cell matrix (Run of RX Rvw Body Tests), so the tests read without the table.
enum 96892 "RX Rvw Temp"
{
    Extensible = false;
    value(0; None) { }
    value(1; TenantLayout) { }
    value(2; EmptySelection) { }
    value(3; TenantThenEmpty) { }
}

// local object: names a number of the cell matrix (Run of RX Rvw Body Tests), so the tests read without the table.
enum 96893 "RX Rvw Stored"
{
    Extensible = false;
    value(0; None) { }
    value(1; RdlcCompany) { }
    value(2; RdlcEmptyCompany) { }
    value(3; RdlcBoth) { }
    value(4; WordCompany) { }
    value(5; WordOtherCompany) { }
    value(6; TenantRow) { }
    value(7; WordEmptyCompany) { }
    value(8; RdlcOtherCompany) { }
}

// local object: names a number of the cell matrix (Run of RX Rvw Body Tests), so the tests read without the table.
enum 96894 "RX Rvw Rec"
{
    Extensible = false;
    value(0; HeadFiltered) { }
    value(1; HeadUnfiltered) { }
    value(2; ChildUnfiltered) { }
    value(3; ChildFiltered) { }
    value(4; HeadNoRow) { }
}


// local object: builds the rows, the stored layout state, the save and the body of one cell.
codeunit 96895 "RX Rvw Lib"
{
    procedure StaticDocx(): Text
    var
        B64: TextBuilder;
    begin
        B64.Append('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');
        B64.Append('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');
        B64.Append('fCB0CzEUq/VZNBZx1chNLf9XTCzMqtqoslLrSopaVlJ/m/Gr99h/AlBLAwQUAAAACACQgoRdOloExBgBAADuAgAAEwAAAFtDb250ZW50X1R5cGVzXS54bWylkr9OwzAQxl8l8ooShw4IoaQdgBU6MLBa9iWx8D/5LqU8GwOPxCtwSaEDoFLU0b677/fdp3t/fWtWW++KDWS0MbTivKpFAUFHY0PfipG68lKsls3DSwIsuDVgKwaidCUl6gG8wiomCFzpYvaK+Jl7mZR+Uj3IRV1fSB0DQaCSJg2xbG6gU6Oj4nbL3zssj4vietc3oVqhUnJWK+Ky3ATzDVLGrrMaTNSj55HqOWaTctSAyL69q/YVr2w4m+Xlr+QMDv+H/tyt4sm5BwebcI+45yizNVCsVaY75VlPspl1jgklK1enrgqTdwOm5H0TZLJwGD5FIxGIOBg8mf4j6C/lgx70iBT9o3fSEvg/TBwvtDhSSc7Xu/wAUEsBAhQDFAAAAAgAkIKEXYqVCi03AgAAKgcAABEAAAAAAAAAAAAAAIABAAAAAHdvcmQvZG9jdW1lbnQueG1sUEsBAhQDFAAAAAgAkIKEXfyeaJd4AAAAjAAAABAAAAAAAAAAAAAAAIABZgIAAGRvY1Byb3BzL2FwcC54bWxQSwECFAMUAAAACACQgoRdLy+HopwBAAAxBQAAEQAAAAAAAAAAAAAAgAEMAwAAd29yZC9zZXR0aW5ncy54bWxQSwECFAMUAAAACACQgoRddZyYHdEEAADYIQAAEgAAAAAAAAAAAAAAgAHXBAAAY3VzdG9tWG1sL2l0ZW0ueG1sUEsBAhQDFAAAAAgAkIKEXXw1BsKABQAAuiQAABMAAAAAAAAAAAAAAIAB2AkAAGN1c3RvbVhtbC9pdGVtMi54bWxQSwECFAMUAAAACACQgoRdsQdTOeIAAADLAQAACwAAAAAAAAAAAAAAgAGJDwAAX3JlbHMvLnJlbHNQSwECFAMUAAAACACQgoRdnPNWZu4AAABXAgAAHAAAAAAAAAAAAAAAgAGUEAAAd29yZC9fcmVscy9kb2N1bWVudC54bWwucmVsc1BLAQIUAxQAAAAIAJCChF06WgTEGAEAAO4CAAATAAAAAAAAAAAAAACAAbwRAABbQ29udGVudF9UeXBlc10ueG1sUEsFBgAAAAAIAAgAAQIAAAUTAAAAAA==');
        exit(B64.ToText());
    end;

    procedure Rows(N: Integer)
    var
        Row: Record "RX Rvw Row";
        Kid: Record "RX Rvw Kid";
        I: Integer;
    begin
        Row.DeleteAll();
        Kid.DeleteAll();
        for I := 1 to N do begin
            Row.Init();
            Row.Id := I;
            Row.Txt := 'RXRVWROW' + Format(I);
            Row.Alt := I + 100;
            Row.Insert();
            Kid.Init();
            Kid.Id := I;
            Kid.Ref := I;
            Kid.Ref2 := I + 100;
            Kid.Txt := 'RXRVWKID' + Format(I);
            Kid.Insert();
        end;
    end;

    procedure TempTenant(ReportId: Integer)
    var
        TenantLayout: Record "Tenant Report Layout";
        Selection: Record "Report Layout Selection";
        Base64: Codeunit "Base64 Convert";
        TempBlob: Codeunit "Temp Blob";
        OutS: OutStream;
        InS: InStream;
        NullGuid: Guid;
    begin
        TempBlob.CreateOutStream(OutS);
        Base64.FromBase64(StaticDocx(), OutS);
        TempBlob.CreateInStream(InS);
        TenantLayout.SetRange("Report ID", ReportId);
        TenantLayout.DeleteAll();
        TenantLayout.Reset();
        TenantLayout.Init();
        TenantLayout."Report ID" := ReportId;
        TenantLayout.Name := '{5B2E8C41-9D7A-4F36-B1C0-2A6E4D8F9C17}';
        TenantLayout."Layout Format" := TenantLayout."Layout Format"::Word;
        TenantLayout.Description := 'RX Rvw user-defined word layout';
        TenantLayout.Layout.ImportStream(InS, 'RX Rvw user-defined word layout');
        TenantLayout.Insert();
        Selection.SetTempLayoutSelectedName('{5B2E8C41-9D7A-4F36-B1C0-2A6E4D8F9C17}', NullGuid);
    end;

    // Temp: 0 no setter call; 1 a temporary Word tenant layout; 2 an empty temporary selection; 3 the tenant layout, then cleared by an empty one.
    procedure SetTemp(ReportId: Integer; Temp: Integer)
    var
        Selection: Record "Report Layout Selection";
        NullGuid: Guid;
    begin
        case Temp of
            1:
                TempTenant(ReportId);
            2:
                Selection.SetTempLayoutSelectedName('', NullGuid);
            3:
                begin
                    TempTenant(ReportId);
                    Selection.SetTempLayoutSelectedName('', NullGuid);
                end;
        end;
    end;

    // Stored: 0 none; 1 RDLC (built-in) of the company; 2 RDLC (built-in) of an empty company; 3 both; 4 Word (built-in) of the company;
    // 5 Word (built-in) of another company; 6 a Tenant Report Layout Selection row naming the layout of the report; 7 Word (built-in) of an empty
    // company name; 8 RDLC (built-in) of another company.
    procedure Store(ReportId: Integer; State: Integer)
    var
        Selection: Record "Report Layout Selection";
        TenantSelection: Record "Tenant Report Layout Selection";
        NullGuid: Guid;
    begin
        Selection.SetRange("Report ID", ReportId);
        Selection.DeleteAll();
        TenantSelection.SetRange("Report ID", ReportId);
        TenantSelection.DeleteAll();
        case State of
            1:
                Row(ReportId, CopyStr(CompanyName(), 1, 30), Selection.Type::"RDLC (built-in)");
            2:
                Row(ReportId, '', Selection.Type::"RDLC (built-in)");
            3:
                begin
                    Row(ReportId, CopyStr(CompanyName(), 1, 30), Selection.Type::"RDLC (built-in)");
                    Row(ReportId, '', Selection.Type::"RDLC (built-in)");
                end;
            4:
                Row(ReportId, CopyStr(CompanyName(), 1, 30), Selection.Type::"Word (built-in)");
            5:
                Row(ReportId, 'Another Company', Selection.Type::"Word (built-in)");
            7:
                Row(ReportId, '', Selection.Type::"Word (built-in)");
            8:
                Row(ReportId, 'Another Company', Selection.Type::"RDLC (built-in)");
            6:
                begin
                    TenantSelection.Init();
                    TenantSelection."Report ID" := ReportId;
                    TenantSelection."Company Name" := CopyStr(CompanyName(), 1, 30);
                    TenantSelection."Layout Name" := 'RX Rvw Layout';
                    TenantSelection."App ID" := NullGuid;
                    TenantSelection.Insert();
                end;
        end;
    end;

    local procedure Row(ReportId: Integer; Company: Text[30]; TypeValue: Integer)
    var
        Selection: Record "Report Layout Selection";
    begin
        Selection.Init();
        Selection."Report ID" := ReportId;
        Selection."Company Name" := Company;
        Selection.Type := TypeValue;
        Selection."Custom Report Layout Code" := '';
        Selection.Insert();
    end;

    procedure Cleanup(ReportId: Integer)
    var
        Selection: Record "Report Layout Selection";
        TenantSelection: Record "Tenant Report Layout Selection";
        TenantLayout: Record "Tenant Report Layout";
    begin
        Selection.SetRange("Report ID", ReportId);
        Selection.DeleteAll();
        TenantSelection.SetRange("Report ID", ReportId);
        TenantSelection.DeleteAll();
        TenantLayout.SetRange("Report ID", ReportId);
        TenantLayout.DeleteAll();
        Selection.ClearTempLayoutSelected();
    end;

    // Rec: 0 the head table filtered to row 1; 1 the head table unfiltered; 2 the child table unfiltered; 3 the child table filtered to row 1;
    // 4 the head table filtered to a row that does not exist.
    procedure Record_(var RecRef: RecordRef; Rec: Integer)
    var
        Row: Record "RX Rvw Row";
        Kid: Record "RX Rvw Kid";
    begin
        case Rec of
            0:
                begin
                    Row.SetRange(Id, 1);
                    RecRef.GetTable(Row);
                end;
            1:
                RecRef.GetTable(Row);
            2:
                RecRef.GetTable(Kid);
            3:
                begin
                    Kid.SetRange(Id, 1);
                    RecRef.GetTable(Kid);
                end;
            4:
                begin
                    Row.SetRange(Id, 99);
                    RecRef.GetTable(Row);
                end;
        end;
    end;

    // The four forms: 0 the answer used, 1 a statement, 2 a statement with a RecordRef, 3 the answer used with a RecordRef.
    procedure Save(ReportId: Integer; Form: Integer; Rec: Integer; var TempBlob: Codeunit "Temp Blob")
    var
        RecRef: RecordRef;
        OutS: OutStream;
        Ok: Boolean;
    begin
        Record_(RecRef, Rec);
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        case Form of
            0:
                Ok := Report.SaveAs(ReportId, '', ReportFormat::Html, OutS);
            1:
                Report.SaveAs(ReportId, '', ReportFormat::Html, OutS);
            2:
                Report.SaveAs(ReportId, '', ReportFormat::Html, OutS, RecRef);
            3:
                Ok := Report.SaveAs(ReportId, '', ReportFormat::Html, OutS, RecRef);
        end;
        if (Form in [0, 3]) and not Ok then
            Error('the answer was false');
    end;

    // The colors of a body in their order: every rgb( or rgba( up to its closing bracket, joined by |.
    procedure Colors(Body: Text): Text
    var
        P: Integer;
        Q: Integer;
        Result: Text;
    begin
        P := StrPos(Body, 'rgb');
        while P > 0 do begin
            Body := CopyStr(Body, P);
            Q := StrPos(Body, ')');
            if Result <> '' then
                Result += '|';
            Result += CopyStr(Body, 1, Q);
            Body := CopyStr(Body, Q + 1);
            P := StrPos(Body, 'rgb');
        end;
        exit(Result);
    end;

    procedure Body(var TempBlob: Codeunit "Temp Blob"): Text
    var
        Msg: Codeunit "Email Message";
        InS: InStream;
        Text: Text;
    begin
        TempBlob.CreateInStream(InS, TextEncoding::UTF8);
        InS.Read(Text);
        Msg.Create('rxrvw@contoso.com', 'RX Rvw subject', Text, true);
        exit(Msg.GetBody());
    end;
}
