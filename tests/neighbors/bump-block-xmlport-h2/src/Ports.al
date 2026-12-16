table 62950 "NXH Buf"
{
    DataClassification = SystemMetadata;
    TableType = Temporary;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

// Stand-in for the corpus support codeunit 69160.
codeunit 62951 "Probe Observer"
{
    var
        Seen: Dictionary of [Text, Text];
        Wanted: Dictionary of [Text, Text];

    procedure Observe(Name: Text; Value: Text)
    begin
        Seen.Set(Name, Value);
    end;

    procedure Expect(Name: Text; Value: Text)
    begin
        Wanted.Set(Name, Value);
    end;

    procedure Verify()
    var
        K: Text;
    begin
        foreach K in Wanted.Keys() do
            if Seen.Get(K) <> Wanted.Get(K) then
                Error('%1: expected [%2] got [%3]', K, Wanted.Get(K), Seen.Get(K));
    end;
}



table 62952 "NXH Item"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Code; Code[20]) { }
        field(2; Name; Text[50]) { trigger OnValidate() begin Log.Add('V.Name ' + Name); if Name = 'bad' then Error('bad name'); end; }
        field(3; Qty; Integer) { trigger OnValidate() begin Log.Add('V.Qty ' + Format(Qty)); end; }
        field(4; Amount; Decimal) { }
        field(5; F5; Text[30]) { }
        field(6; F6; Text[30]) { }
        field(7; F7; Text[30]) { }
        field(8; F8; Text[30]) { }
    }

    keys
    {
        key(PK; Code) { Clustered = true; }
    }

    var
        Log: Codeunit "NXH Log";

    trigger OnInsert()
    begin
        Log.Add('T.OnInsert ' + Code);
    end;
}

codeunit 62953 "NXH Log"
{
    SingleInstance = true;

    var
        Trace: List of [Text];
        TheDoc: Text;
        ThePort: Integer;
        Inits: Integer;
        BreakAt: Integer;

    procedure Reset(NewBreakAt: Integer)
    begin
        Clear(Trace);
        Inits := 0;
        BreakAt := NewBreakAt;
    end;

    procedure Add(Line: Text)
    begin
        Trace.Add(Line);
    end;

    procedure NextInit(): Boolean
    begin
        Inits += 1;
        Add('init ' + Format(Inits));
        exit(Inits = BreakAt);
    end;

    procedure Dump(): Text
    var
        Line: Text;
        Result: Text;
    begin
        foreach Line in Trace do
            Result += Line + ',';
        exit(Result);
    end;

    procedure Setup(Doc: Text; PortId: Integer)
    begin
        TheDoc := Doc;
        ThePort := PortId;
    end;

    procedure Doc(): Text
    begin
        exit(TheDoc);
    end;

    procedure PortId(): Integer
    begin
        exit(ThePort);
    end;
}

codeunit 62954 "NXH Runner"
{
    trigger OnRun()
    var
        Log: Codeunit "NXH Log";
        Buf: Record "NXH Buf" temporary;
        OS: OutStream;
        InS: InStream;
    begin
        Buf.Insert();
        Buf.Data.CreateOutStream(OS, TextEncoding::UTF8);
        OS.WriteText(Log.Doc());
        Buf.Modify();
        Buf.CalcFields(Data);
        Buf.Data.CreateInStream(InS, TextEncoding::UTF8);
        Xmlport.Import(Log.PortId(), InS);
    end;
}

codeunit 62956 "NXH Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::"NXH Item", 'OnAfterInsertEvent', '', false, false)]
    local procedure OnAfterInsert(var Rec: Record "NXH Item")
    var
        Log: Codeunit "NXH Log";
    begin
        Log.Add('S.OnAfterInsert ' + Rec.Code);
    end;
}

codeunit 62955 "NXH Helper"
{
    procedure DumpRows(): Text
    var
        Item: Record "NXH Item";
        Result: Text;
    begin
        if Item.FindSet() then
            repeat
                Result += Item.Code + '=' + Item.Name + ':' + Format(Item.Qty) + ':' + Format(Item.Amount, 0, 9) + ';';
            until Item.Next() = 0;
        exit(Result);
    end;

    // Wipes, commits one row S0, imports inside Codeunit.Run (a failed import is rolled back) and returns the outcome, the rows and the trigger trace.
    procedure Import(PortId: Integer; Doc: Text): Text
    begin
        exit(ImportB(PortId, Doc, 0));
    end;

    procedure ImportB(PortId: Integer; Doc: Text; BreakAt: Integer): Text
    var
        Item: Record "NXH Item";
        Log: Codeunit "NXH Log";
        Outcome: Text;
    begin
        Item.DeleteAll();
        Item.Code := 'S0';
        Item.Name := 's';
        Item.Insert();
        Commit();
        Log.Reset(BreakAt);
        Log.Setup(Doc, PortId);
        ClearLastError();
        if Codeunit.Run(Codeunit::"NXH Runner") then
            Outcome := 'ok'
        else
            Outcome := 'error:' + GetLastErrorText() + '|' + GetLastErrorCode();
        exit(Outcome + ' ## rows=' + DumpRows() + ' ## trace=' + Log.Dump());
    end;
}


xmlport 62960 "NXH One"
{
    Format = Xml;
    Direction = Both;
    Namespaces = p = 'urn:xp';
    UseRequestPage = false;


    schema
    {
        textelement(Items)
        {
            NamespacePrefix = 'p';
            tableelement(Item; "NXH Item")
            {
                NamespacePrefix = 'p';
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }
                fieldelement(Qty; Item.Qty) { NamespacePrefix = 'p'; }
            }
        }
    }
}

xmlport 62961 "NXH OneTrig"
{
    Format = Xml;
    Direction = Both;
    Namespaces = p = 'urn:xp';
    UseRequestPage = false;


    schema
    {
        textelement(Items)
        {
            NamespacePrefix = 'p';
            tableelement(Item; "NXH Item")
            {
                NamespacePrefix = 'p';
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }
                fieldelement(Qty; Item.Qty) { NamespacePrefix = 'p'; }
                trigger OnAfterInitRecord()
                begin
                end;
            }
        }
    }
}

xmlport 62962 "NXH Two"
{
    Format = Xml;
    Direction = Both;
    Namespaces = p = 'urn:xp', q = 'urn:xq';
    UseRequestPage = false;


    schema
    {
        textelement(Items)
        {
            NamespacePrefix = 'p';
            tableelement(Item; "NXH Item")
            {
                NamespacePrefix = 'p';
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }
                fieldelement(Qty; Item.Qty) { NamespacePrefix = 'p'; }
            }
        }
    }
}

xmlport 62963 "NXH FieldsOnlyLax"
{
    Format = Xml;
    Direction = Both;
    Namespaces = p = 'urn:xp';
    UseRequestPage = false;
    UseLax = true;

    schema
    {
        textelement(Items)
        {
            
            tableelement(Item; "NXH Item")
            {
                
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }
                trigger OnBeforeInsertRecord()
                var
                    Log: Codeunit "NXH Log";
                begin
                    Log.Add('BeforeInsert ' + Item.Code);
                end;

                trigger OnAfterInsertRecord()
                var
                    Log: Codeunit "NXH Log";
                begin
                    Log.Add('AfterInsert ' + Item.Code);
                end;
            }
        }
    }
}

xmlport 62964 "NXH FieldsOnlyLaxPlain"
{
    Format = Xml;
    Direction = Both;
    Namespaces = p = 'urn:xp';
    UseRequestPage = false;
    UseLax = true;

    schema
    {
        textelement(Items)
        {
            
            tableelement(Item; "NXH Item")
            {
                
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }
            }
        }
    }
}

xmlport 62965 "NXH FieldsOnlyLaxOne"
{
    Format = Xml;
    Direction = Both;
    Namespaces = p = 'urn:xp';
    UseRequestPage = false;
    UseLax = true;

    schema
    {
        textelement(Items)
        {
            
            tableelement(Item; "NXH Item")
            {
                
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }
                trigger OnBeforeInsertRecord()
                var
                    Log: Codeunit "NXH Log";
                begin
                    Log.Add('BeforeInsert ' + Item.Code);
                end;
            }
        }
    }
}

xmlport 62966 "NXH BrkOne2"
{
    Format = Xml;
    Direction = Both;
    Namespaces = p = 'urn:xp';
    UseRequestPage = false;


    schema
    {
        textelement(Items)
        {
            NamespacePrefix = 'p';
            tableelement(Item; "NXH Item")
            {
                NamespacePrefix = 'p';
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }
                trigger OnAfterInitRecord()
                var
                    Log: Codeunit "NXH Log";
                begin
                    if Log.NextInit() then
                        currXMLport.Break();
                end;
            }
        }
    }
}

xmlport 62967 "NXH BrkOneLax3"
{
    Format = Xml;
    Direction = Both;
    Namespaces = p = 'urn:xp';
    UseRequestPage = false;
    UseLax = true;

    schema
    {
        textelement(Items)
        {
            NamespacePrefix = 'p';
            tableelement(Item; "NXH Item")
            {
                NamespacePrefix = 'p';
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }
                fieldelement(Qty; Item.Qty) { NamespacePrefix = 'p'; }
                trigger OnAfterInitRecord()
                var
                    Log: Codeunit "NXH Log";
                begin
                    if Log.NextInit() then
                        currXMLport.Break();
                end;
            }
        }
    }
}

xmlport 62968 "NXH BrkOne3Ins"
{
    Format = Xml;
    Direction = Both;
    Namespaces = p = 'urn:xp';
    UseRequestPage = false;


    schema
    {
        textelement(Items)
        {
            NamespacePrefix = 'p';
            tableelement(Item; "NXH Item")
            {
                NamespacePrefix = 'p';
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }
                fieldelement(Qty; Item.Qty) { NamespacePrefix = 'p'; }
                trigger OnAfterInitRecord()
                var
                    Log: Codeunit "NXH Log";
                begin
                    if Log.NextInit() then
                        currXMLport.Break();
                end;
                trigger OnBeforeInsertRecord()
                var
                    Log: Codeunit "NXH Log";
                begin
                    Log.Add('BeforeInsert ' + Item.Code);
                end;

                trigger OnAfterInsertRecord()
                var
                    Log: Codeunit "NXH Log";
                begin
                    Log.Add('AfterInsert ' + Item.Code);
                end;
            }
        }
    }
}

xmlport 62969 "NXH BrkTwoLax2"
{
    Format = Xml;
    Direction = Both;
    Namespaces = p = 'urn:xp', q = 'urn:xq';
    UseRequestPage = false;
    UseLax = true;

    schema
    {
        textelement(Items)
        {
            NamespacePrefix = 'p';
            tableelement(Item; "NXH Item")
            {
                NamespacePrefix = 'p';
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }
                trigger OnAfterInitRecord()
                var
                    Log: Codeunit "NXH Log";
                begin
                    if Log.NextInit() then
                        currXMLport.Break();
                end;
            }
        }
    }
}

xmlport 62970 "NXH BrkOne3"
{
    Format = Xml;
    Direction = Both;
    Namespaces = p = 'urn:xp';
    UseRequestPage = false;


    schema
    {
        textelement(Items)
        {
            NamespacePrefix = 'p';
            tableelement(Item; "NXH Item")
            {
                NamespacePrefix = 'p';
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }
                fieldelement(Qty; Item.Qty) { NamespacePrefix = 'p'; }
                trigger OnAfterInitRecord()
                var
                    Log: Codeunit "NXH Log";
                begin
                    if Log.NextInit() then
                        currXMLport.Break();
                end;
            }
        }
    }
}
