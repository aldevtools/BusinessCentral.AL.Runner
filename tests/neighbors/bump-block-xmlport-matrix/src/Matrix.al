// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-xmlport-object
// Scope: in-scope
// Fixtures used: self-contained table 62885, SingleInstance log 62886, runner 62887, helper 62888, table event subscriber 62889, xmlports 62890 to 62909, 62929 to 62931 and 62933 to 62940, test codeunits 62920 to 62927, 62932 and 62941; Probe Observer 62884 (own copy)
// Probe: written against a local BC service tier; every literal asserted below is what that tier produced. The corpus CI matrix checks the BC versions.
// Facts: XmlPort import of a document with a prefixed root (p:Items, p = 'urn:xp') whose table or field element carries a default namespace (xmlns="...") instead of a prefix (runner pull request 10805).
// Each axis is crossed with the namespace variants, so row history, field count, trigger state and namespace identity are never held constant:
//   A  row position (first row, after 1, 2, 3, 4 and 9 good rows) x variant (default namespace on the table element with plain or prefixed fields, on field 2 or 3) x 0 or 2 good rows after it x a port without and with UseLax
//   B  an earlier row with a duplicate key or a conversion error, 0 or 1 good rows before it, 0 or 2 good rows between it and the namespace row; and the error and the namespace shape in one row
//   C  ports with 1, 2, 3, 4, 5, 6 and 8 field elements (UseLax on 6): default namespace on the table element and on every field element, in the first row and after two good rows
//   D  ports with OnAfterInitRecord (Break at row 0 = never, 1, 2 or 3), OnBeforeInsertRecord, OnAfterInsertRecord, OnAfterAssignField, a table OnValidate and a table event subscriber, all traced; with and without UseLax;
//      a validation error ('bad' in Name) before, in and after the namespace row
//   E  ports whose field elements lie in urn:xp or urn:xq in every combination (and a table element in urn:xq): default namespace of urn:xp or urn:xq on the table element or on one field element, plain or
//      prefixed fields, swapped prefixes; as the first row and after one good row
//   F  prefixes the document binds again (q for urn:xp, p or q for a foreign uri, p for urn:xq, a third prefix r) on one field element or on the table element, with a prefixed or a default-namespace table element
//   G  eight roots (right or wrong name; prefixed, default namespace of urn:xp, of a foreign uri, none) x five table and field shapes (prefixed, plain, default namespace on the table element)
//   H  one decision per element, in the order BC takes it: the field written out of order in another spelling (default namespace, another prefix) on a strict and a UseLax port; an error in OnAfterInitRecord before the namespace
//      shape; later rows and siblings after a Break in row 1; a FieldsOnly port with another prefix of the same uri on the row or on the field, with the prefix bound twice and with a default namespace; the empty declaration
//      xmlns="" on the row with a default-namespace or a plain field; another foreign uri, an attribute beside the declaration and white space between the elements; a duplicate key in row 2 of an all-prefixed
//      document of 5 and 6 rows on a strict port, a UseLax port and a port without namespaces
//   H2 the same decisions on other ports (codeunit 62941): a port with one prefix (p = 'urn:xp'; strict, UseLax, and with an empty OnAfterInitRecord) with a default namespace of its own uri, of another uri, of urn:xq and
//      empty, on the row and on field 1, 2 or 3, also after a good row; white space between the elements; the empty declaration xmlns=""; an attribute on the row, on a field, beside the declaration or on a prefixed element;
//      text beside the elements and an element below a field; a FieldsOnly port (prefixed fields, plain Items and Item) on which a prefix is bound to urn:other or to a default namespace on the field, the row or the root,
//      strict and UseLax (UseLax gives one schema error for every document, see H2_fol_*); the H_fo_* documents on the UseLax FieldsOnly port; Break in OnAfterInitRecord of row 1 on three more ports
//      (two fields, three fields with UseLax, three fields with one prefix) with the documents of H_brk1_*
table 62883 "LT XpM Buf"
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

// Stand-in for the corpus support codeunit 69160 of the AL Language Coverage Tests app.
codeunit 62884 "Probe Observer"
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


// Each import runs inside Codeunit.Run after a Commit with one committed row (S0), so the rows after a failed import show whether the import is rolled back; an in-memory trace of the table, field and xmlport
// triggers and of the table event subscriber shows what ran before the error.
// singleinstance-shared-on-purpose: every test starts with Helper.ImportB, which resets the log; the trace is read by the same test that wrote it.
// BC versions: 27, 28, 29

table 62885 "LT XpM Item"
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
        Log: Codeunit "LT XpM Log";

    trigger OnInsert()
    begin
        Log.Add('T.OnInsert ' + Code);
    end;
}

codeunit 62886 "LT XpM Log"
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

codeunit 62887 "LT XpM Runner"
{
    trigger OnRun()
    var
        Log: Codeunit "LT XpM Log";
        Buf: Record "LT XpM Buf" temporary;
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

codeunit 62889 "LT XpM Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::"LT XpM Item", 'OnAfterInsertEvent', '', false, false)]
    local procedure OnAfterInsert(var Rec: Record "LT XpM Item")
    var
        Log: Codeunit "LT XpM Log";
    begin
        Log.Add('S.OnAfterInsert ' + Rec.Code);
    end;
}

codeunit 62888 "LT XpM Helper"
{
    procedure DumpRows(): Text
    var
        Item: Record "LT XpM Item";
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
        Item: Record "LT XpM Item";
        Log: Codeunit "LT XpM Log";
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
        if Codeunit.Run(Codeunit::"LT XpM Runner") then
            Outcome := 'ok'
        else
            Outcome := 'error:' + GetLastErrorText() + '|' + GetLastErrorCode();
        exit(Outcome + ' ## rows=' + DumpRows() + ' ## trace=' + Log.Dump());
    end;
}

xmlport 62890 "LT XpM P1"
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
            tableelement(Item; "LT XpM Item")
            {
                NamespacePrefix = 'p';
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
            }
        }
    }
}

xmlport 62891 "LT XpM P2"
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
            tableelement(Item; "LT XpM Item")
            {
                NamespacePrefix = 'p';
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }
            }
        }
    }
}

xmlport 62892 "LT XpM P3"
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
            tableelement(Item; "LT XpM Item")
            {
                NamespacePrefix = 'p';
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }
                fieldelement(Qty; Item.Qty) { NamespacePrefix = 'p'; }
            }
        }
    }
}

xmlport 62893 "LT XpM P4"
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
            tableelement(Item; "LT XpM Item")
            {
                NamespacePrefix = 'p';
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }
                fieldelement(Qty; Item.Qty) { NamespacePrefix = 'p'; }
                fieldelement(Amount; Item.Amount) { NamespacePrefix = 'p'; }
            }
        }
    }
}

xmlport 62894 "LT XpM P5"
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
            tableelement(Item; "LT XpM Item")
            {
                NamespacePrefix = 'p';
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }
                fieldelement(Qty; Item.Qty) { NamespacePrefix = 'p'; }
                fieldelement(Amount; Item.Amount) { NamespacePrefix = 'p'; }
                fieldelement(F5; Item.F5) { NamespacePrefix = 'p'; }
            }
        }
    }
}

xmlport 62895 "LT XpM P6"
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
            tableelement(Item; "LT XpM Item")
            {
                NamespacePrefix = 'p';
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }
                fieldelement(Qty; Item.Qty) { NamespacePrefix = 'p'; }
                fieldelement(Amount; Item.Amount) { NamespacePrefix = 'p'; }
                fieldelement(F5; Item.F5) { NamespacePrefix = 'p'; }
                fieldelement(F6; Item.F6) { NamespacePrefix = 'p'; }
            }
        }
    }
}

xmlport 62896 "LT XpM P8"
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
            tableelement(Item; "LT XpM Item")
            {
                NamespacePrefix = 'p';
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }
                fieldelement(Qty; Item.Qty) { NamespacePrefix = 'p'; }
                fieldelement(Amount; Item.Amount) { NamespacePrefix = 'p'; }
                fieldelement(F5; Item.F5) { NamespacePrefix = 'p'; }
                fieldelement(F6; Item.F6) { NamespacePrefix = 'p'; }
                fieldelement(F7; Item.F7) { NamespacePrefix = 'p'; }
                fieldelement(F8; Item.F8) { NamespacePrefix = 'p'; }
            }
        }
    }
}

xmlport 62897 "LT XpM L3"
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
            tableelement(Item; "LT XpM Item")
            {
                NamespacePrefix = 'p';
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }
                fieldelement(Qty; Item.Qty) { NamespacePrefix = 'p'; }
            }
        }
    }
}

xmlport 62898 "LT XpM L6"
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
            tableelement(Item; "LT XpM Item")
            {
                NamespacePrefix = 'p';
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }
                fieldelement(Qty; Item.Qty) { NamespacePrefix = 'p'; }
                fieldelement(Amount; Item.Amount) { NamespacePrefix = 'p'; }
                fieldelement(F5; Item.F5) { NamespacePrefix = 'p'; }
                fieldelement(F6; Item.F6) { NamespacePrefix = 'p'; }
            }
        }
    }
}

xmlport 62899 "LT XpM T3"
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
            tableelement(Item; "LT XpM Item")
            {
                NamespacePrefix = 'p';
                fieldelement(Code; Item.Code)
                {
                    NamespacePrefix = 'p';
                    trigger OnAfterAssignField()
                    var
                        Log: Codeunit "LT XpM Log";
                    begin
                        Log.Add('AfterAssign Code');
                    end;
                }
                fieldelement(Name; Item.Name)
                {
                    NamespacePrefix = 'p';
                    trigger OnAfterAssignField()
                    var
                        Log: Codeunit "LT XpM Log";
                    begin
                        Log.Add('AfterAssign Name');
                    end;
                }
                fieldelement(Qty; Item.Qty)
                {
                    NamespacePrefix = 'p';
                    trigger OnAfterAssignField()
                    var
                        Log: Codeunit "LT XpM Log";
                    begin
                        Log.Add('AfterAssign Qty');
                    end;
                }
                trigger OnAfterInitRecord()
                var
                    Log: Codeunit "LT XpM Log";
                begin
                    if Log.NextInit() then
                        currXMLport.Break();
                end;

                trigger OnBeforeInsertRecord()
                var
                    Log: Codeunit "LT XpM Log";
                begin
                    Log.Add('BeforeInsert ' + Item.Code);
                end;

                trigger OnAfterInsertRecord()
                var
                    Log: Codeunit "LT XpM Log";
                begin
                    Log.Add('AfterInsert ' + Item.Code);
                end;

            }
        }
    }
}

xmlport 62900 "LT XpM TL3"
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
            tableelement(Item; "LT XpM Item")
            {
                NamespacePrefix = 'p';
                fieldelement(Code; Item.Code)
                {
                    NamespacePrefix = 'p';
                    trigger OnAfterAssignField()
                    var
                        Log: Codeunit "LT XpM Log";
                    begin
                        Log.Add('AfterAssign Code');
                    end;
                }
                fieldelement(Name; Item.Name)
                {
                    NamespacePrefix = 'p';
                    trigger OnAfterAssignField()
                    var
                        Log: Codeunit "LT XpM Log";
                    begin
                        Log.Add('AfterAssign Name');
                    end;
                }
                fieldelement(Qty; Item.Qty)
                {
                    NamespacePrefix = 'p';
                    trigger OnAfterAssignField()
                    var
                        Log: Codeunit "LT XpM Log";
                    begin
                        Log.Add('AfterAssign Qty');
                    end;
                }
                trigger OnAfterInitRecord()
                var
                    Log: Codeunit "LT XpM Log";
                begin
                    if Log.NextInit() then
                        currXMLport.Break();
                end;

                trigger OnBeforeInsertRecord()
                var
                    Log: Codeunit "LT XpM Log";
                begin
                    Log.Add('BeforeInsert ' + Item.Code);
                end;

                trigger OnAfterInsertRecord()
                var
                    Log: Codeunit "LT XpM Log";
                begin
                    Log.Add('AfterInsert ' + Item.Code);
                end;

            }
        }
    }
}

xmlport 62901 "LT XpM Mppq"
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
            tableelement(Item; "LT XpM Item")
            {
                NamespacePrefix = 'p';
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }
                fieldelement(Qty; Item.Qty) { NamespacePrefix = 'q'; }
            }
        }
    }
}

xmlport 62902 "LT XpM Mpqp"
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
            tableelement(Item; "LT XpM Item")
            {
                NamespacePrefix = 'p';
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'q'; }
                fieldelement(Qty; Item.Qty) { NamespacePrefix = 'p'; }
            }
        }
    }
}

xmlport 62903 "LT XpM Mpqq"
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
            tableelement(Item; "LT XpM Item")
            {
                NamespacePrefix = 'p';
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'q'; }
                fieldelement(Qty; Item.Qty) { NamespacePrefix = 'q'; }
            }
        }
    }
}

xmlport 62904 "LT XpM Mqpp"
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
            tableelement(Item; "LT XpM Item")
            {
                NamespacePrefix = 'p';
                fieldelement(Code; Item.Code) { NamespacePrefix = 'q'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }
                fieldelement(Qty; Item.Qty) { NamespacePrefix = 'p'; }
            }
        }
    }
}

xmlport 62905 "LT XpM Mqpq"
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
            tableelement(Item; "LT XpM Item")
            {
                NamespacePrefix = 'p';
                fieldelement(Code; Item.Code) { NamespacePrefix = 'q'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }
                fieldelement(Qty; Item.Qty) { NamespacePrefix = 'q'; }
            }
        }
    }
}

xmlport 62906 "LT XpM Mqqp"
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
            tableelement(Item; "LT XpM Item")
            {
                NamespacePrefix = 'p';
                fieldelement(Code; Item.Code) { NamespacePrefix = 'q'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'q'; }
                fieldelement(Qty; Item.Qty) { NamespacePrefix = 'p'; }
            }
        }
    }
}

xmlport 62907 "LT XpM Mqqq"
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
            tableelement(Item; "LT XpM Item")
            {
                NamespacePrefix = 'p';
                fieldelement(Code; Item.Code) { NamespacePrefix = 'q'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'q'; }
                fieldelement(Qty; Item.Qty) { NamespacePrefix = 'q'; }
            }
        }
    }
}

xmlport 62908 "LT XpM NQ_pqp"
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
            tableelement(Item; "LT XpM Item")
            {
                NamespacePrefix = 'q';
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'q'; }
                fieldelement(Qty; Item.Qty) { NamespacePrefix = 'p'; }
            }
        }
    }
}

xmlport 62909 "LT XpM NQ_ppp"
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
            tableelement(Item; "LT XpM Item")
            {
                NamespacePrefix = 'q';
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }
                fieldelement(Qty; Item.Qty) { NamespacePrefix = 'p'; }
            }
        }
    }
}

xmlport 62930 "LT XpM T3E"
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
            tableelement(Item; "LT XpM Item")
            {
                NamespacePrefix = 'p';
                fieldelement(Code; Item.Code)
                {
                    NamespacePrefix = 'p';
                    trigger OnAfterAssignField()
                    var
                        Log: Codeunit "LT XpM Log";
                    begin
                        Log.Add('AfterAssign Code');
                    end;
                }
                fieldelement(Name; Item.Name)
                {
                    NamespacePrefix = 'p';
                    trigger OnAfterAssignField()
                    var
                        Log: Codeunit "LT XpM Log";
                    begin
                        Log.Add('AfterAssign Name');
                    end;
                }
                fieldelement(Qty; Item.Qty)
                {
                    NamespacePrefix = 'p';
                    trigger OnAfterAssignField()
                    var
                        Log: Codeunit "LT XpM Log";
                    begin
                        Log.Add('AfterAssign Qty');
                    end;
                }
                trigger OnAfterInitRecord()
                var
                    Log: Codeunit "LT XpM Log";
                begin
                    if Log.NextInit() then
                        Error('init boom');
                end;

                trigger OnBeforeInsertRecord()
                var
                    Log: Codeunit "LT XpM Log";
                begin
                    Log.Add('BeforeInsert ' + Item.Code);
                end;

                trigger OnAfterInsertRecord()
                var
                    Log: Codeunit "LT XpM Log";
                begin
                    Log.Add('AfterInsert ' + Item.Code);
                end;

            }
        }
    }
}

xmlport 62929 "LT XpM FO"
{
    Format = Xml;
    Direction = Both;
    Namespaces = p = 'urn:xp';
    UseRequestPage = false;

    schema
    {
        textelement(Items)
        {
            tableelement(Item; "LT XpM Item")
            {
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }

                trigger OnBeforeInsertRecord()
                var
                    Log: Codeunit "LT XpM Log";
                begin
                    Log.Add('BeforeInsert ' + Item.Code);
                end;

                trigger OnAfterInsertRecord()
                var
                    Log: Codeunit "LT XpM Log";
                begin
                    Log.Add('AfterInsert ' + Item.Code);
                end;
            }
        }
    }
}

xmlport 62931 "LT XpM NoNs"
{
    Format = Xml;
    Direction = Both;
    UseRequestPage = false;

    schema
    {
        textelement(Items)
        {
            tableelement(Item; "LT XpM Item")
            {
                fieldelement(Code; Item.Code) { }
                fieldelement(Name; Item.Name) { }
                fieldelement(Qty; Item.Qty) { }
            }
        }
    }
}

xmlport 62933 "LT XpM OP"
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
            tableelement(Item; "LT XpM Item")
            {
                NamespacePrefix = 'p';
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }
                fieldelement(Qty; Item.Qty) { NamespacePrefix = 'p'; }
            }
        }
    }
}

xmlport 62934 "LT XpM OPL"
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
            tableelement(Item; "LT XpM Item")
            {
                NamespacePrefix = 'p';
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }
                fieldelement(Qty; Item.Qty) { NamespacePrefix = 'p'; }
            }
        }
    }
}

xmlport 62935 "LT XpM FOL"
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
            tableelement(Item; "LT XpM Item")
            {
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }

                trigger OnBeforeInsertRecord()
                var
                    Log: Codeunit "LT XpM Log";
                begin
                    Log.Add('BeforeInsert ' + Item.Code);
                end;

                trigger OnAfterInsertRecord()
                var
                    Log: Codeunit "LT XpM Log";
                begin
                    Log.Add('AfterInsert ' + Item.Code);
                end;
            }
        }
    }
}

xmlport 62936 "LT XpM BrkB"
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
            tableelement(Item; "LT XpM Item")
            {
                NamespacePrefix = 'p';
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }

                trigger OnAfterInitRecord()
                var
                    Log: Codeunit "LT XpM Log";
                begin
                    if Log.NextInit() then
                        currXMLport.Break();
                end;
            }
        }
    }
}

xmlport 62937 "LT XpM BrkL"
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
            tableelement(Item; "LT XpM Item")
            {
                NamespacePrefix = 'p';
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }
                fieldelement(Qty; Item.Qty) { NamespacePrefix = 'p'; }

                trigger OnAfterInitRecord()
                var
                    Log: Codeunit "LT XpM Log";
                begin
                    if Log.NextInit() then
                        currXMLport.Break();
                end;
            }
        }
    }
}

xmlport 62938 "LT XpM BrkO"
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
            tableelement(Item; "LT XpM Item")
            {
                NamespacePrefix = 'p';
                fieldelement(Code; Item.Code) { NamespacePrefix = 'p'; }
                fieldelement(Name; Item.Name) { NamespacePrefix = 'p'; }
                fieldelement(Qty; Item.Qty) { NamespacePrefix = 'p'; }

                trigger OnAfterInitRecord()
                var
                    Log: Codeunit "LT XpM Log";
                begin
                    if Log.NextInit() then
                        currXMLport.Break();
                end;
            }
        }
    }
}

xmlport 62939 "LT XpM OPT"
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
            tableelement(Item; "LT XpM Item")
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

xmlport 62940 "LT XpM OPTL"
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
            tableelement(Item; "LT XpM Item")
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

codeunit 62920 "LT XpM Axis A1"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure A_P3_tp_r1_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure A_P3_tp_r1_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure A_P3_tp_r2_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure A_P3_tp_r2_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure A_P3_tp_r3_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R3</Code><Name>n3</Name><Qty>3</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,');
        Observer.Verify();
    end;

    [Test]
    procedure A_P3_tp_r3_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R3</Code><Name>n3</Name><Qty>3</Qty></Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item><p:Item><p:Code>R5</p:Code><p:Name>n5</p:Name><p:Qty>5</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,');
        Observer.Verify();
    end;

    [Test]
    procedure A_P3_tp_r4_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R4</Code><Name>n4</Name><Qty>4</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,');
        Observer.Verify();
    end;

    [Test]
    procedure A_P3_tp_r4_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R4</Code><Name>n4</Name><Qty>4</Qty></Item><p:Item><p:Code>R5</p:Code><p:Name>n5</p:Name><p:Qty>5</p:Qty></p:Item><p:Item><p:Code>R6</p:Code><p:Name>n6</p:Name><p:Qty>6</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,');
        Observer.Verify();
    end;

    [Test]
    procedure A_P3_tp_r5_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R5</Code><Name>n5</Name><Qty>5</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,');
        Observer.Verify();
    end;

    [Test]
    procedure A_P3_tp_r5_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R5</Code><Name>n5</Name><Qty>5</Qty></Item><p:Item><p:Code>R6</p:Code><p:Name>n6</p:Name><p:Qty>6</p:Qty></p:Item><p:Item><p:Code>R7</p:Code><p:Name>n7</p:Name><p:Qty>7</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,');
        Observer.Verify();
    end;

    [Test]
    procedure A_P3_tp_r10_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item><p:Item><p:Code>R5</p:Code><p:Name>n5</p:Name><p:Qty>5</p:Qty></p:Item><p:Item><p:Code>R6</p:Code><p:Name>n6</p:Name><p:Qty>6</p:Qty></p:Item><p:Item><p:Code>R7</p:Code><p:Name>n7</p:Name><p:Qty>7</p:Qty></p:Item><p:Item><p:Code>R8</p:Code><p:Name>n8</p:Name><p:Qty>8</p:Qty></p:Item><p:Item><p:Code>R9</p:Code><p:Name>n9</p:Name><p:Qty>9</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R10</Code><Name>n10</Name><Qty>10</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,V.Name n5,V.Qty 5,T.OnInsert R5,S.OnAfterInsert R5,V.Name n6,V.Qty 6,T.OnInsert R6,S.OnAfterInsert R6,V.Name n7,V.Qty 7,T.OnInsert R7,S.OnAfterInsert R7,V.Name n8,V.Qty 8,T.OnInsert R8,S.OnAfterInsert R8,V.Name n9,V.Qty 9,T.OnInsert R9,S.OnAfterInsert R9,');
        Observer.Verify();
    end;

    [Test]
    procedure A_P3_tp_r10_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item><p:Item><p:Code>R5</p:Code><p:Name>n5</p:Name><p:Qty>5</p:Qty></p:Item><p:Item><p:Code>R6</p:Code><p:Name>n6</p:Name><p:Qty>6</p:Qty></p:Item><p:Item><p:Code>R7</p:Code><p:Name>n7</p:Name><p:Qty>7</p:Qty></p:Item><p:Item><p:Code>R8</p:Code><p:Name>n8</p:Name><p:Qty>8</p:Qty></p:Item><p:Item><p:Code>R9</p:Code><p:Name>n9</p:Name><p:Qty>9</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R10</Code><Name>n10</Name><Qty>10</Qty></Item><p:Item><p:Code>R11</p:Code><p:Name>n11</p:Name><p:Qty>11</p:Qty></p:Item><p:Item><p:Code>R12</p:Code><p:Name>n12</p:Name><p:Qty>12</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,V.Name n5,V.Qty 5,T.OnInsert R5,S.OnAfterInsert R5,V.Name n6,V.Qty 6,T.OnInsert R6,S.OnAfterInsert R6,V.Name n7,V.Qty 7,T.OnInsert R7,S.OnAfterInsert R7,V.Name n8,V.Qty 8,T.OnInsert R8,S.OnAfterInsert R8,V.Name n9,V.Qty 9,T.OnInsert R9,S.OnAfterInsert R9,');
        Observer.Verify();
    end;

    [Test]
    procedure A_P3_tpp_r1_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure A_P3_tpp_r1_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure A_P3_tpp_r2_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure A_P3_tpp_r2_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure A_P3_tpp_r3_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><Item xmlns="urn:xp"><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,');
        Observer.Verify();
    end;

    [Test]
    procedure A_P3_tpp_r3_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><Item xmlns="urn:xp"><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item><p:Item><p:Code>R5</p:Code><p:Name>n5</p:Name><p:Qty>5</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,');
        Observer.Verify();
    end;

    [Test]
    procedure A_P3_tpp_r4_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><Item xmlns="urn:xp"><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,');
        Observer.Verify();
    end;

    [Test]
    procedure A_P3_tpp_r4_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><Item xmlns="urn:xp"><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></Item><p:Item><p:Code>R5</p:Code><p:Name>n5</p:Name><p:Qty>5</p:Qty></p:Item><p:Item><p:Code>R6</p:Code><p:Name>n6</p:Name><p:Qty>6</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,');
        Observer.Verify();
    end;

    [Test]
    procedure A_P3_tpp_r5_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item><Item xmlns="urn:xp"><p:Code>R5</p:Code><p:Name>n5</p:Name><p:Qty>5</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,');
        Observer.Verify();
    end;

    [Test]
    procedure A_P3_tpp_r5_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item><Item xmlns="urn:xp"><p:Code>R5</p:Code><p:Name>n5</p:Name><p:Qty>5</p:Qty></Item><p:Item><p:Code>R6</p:Code><p:Name>n6</p:Name><p:Qty>6</p:Qty></p:Item><p:Item><p:Code>R7</p:Code><p:Name>n7</p:Name><p:Qty>7</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,');
        Observer.Verify();
    end;

    [Test]
    procedure A_P3_tpp_r10_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item><p:Item><p:Code>R5</p:Code><p:Name>n5</p:Name><p:Qty>5</p:Qty></p:Item><p:Item><p:Code>R6</p:Code><p:Name>n6</p:Name><p:Qty>6</p:Qty></p:Item><p:Item><p:Code>R7</p:Code><p:Name>n7</p:Name><p:Qty>7</p:Qty></p:Item><p:Item><p:Code>R8</p:Code><p:Name>n8</p:Name><p:Qty>8</p:Qty></p:Item><p:Item><p:Code>R9</p:Code><p:Name>n9</p:Name><p:Qty>9</p:Qty></p:Item><Item xmlns="urn:xp"><p:Code>R10</p:Code><p:Name>n10</p:Name><p:Qty>10</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,V.Name n5,V.Qty 5,T.OnInsert R5,S.OnAfterInsert R5,V.Name n6,V.Qty 6,T.OnInsert R6,S.OnAfterInsert R6,V.Name n7,V.Qty 7,T.OnInsert R7,S.OnAfterInsert R7,V.Name n8,V.Qty 8,T.OnInsert R8,S.OnAfterInsert R8,V.Name n9,V.Qty 9,T.OnInsert R9,S.OnAfterInsert R9,');
        Observer.Verify();
    end;

    [Test]
    procedure A_P3_tpp_r10_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item><p:Item><p:Code>R5</p:Code><p:Name>n5</p:Name><p:Qty>5</p:Qty></p:Item><p:Item><p:Code>R6</p:Code><p:Name>n6</p:Name><p:Qty>6</p:Qty></p:Item><p:Item><p:Code>R7</p:Code><p:Name>n7</p:Name><p:Qty>7</p:Qty></p:Item><p:Item><p:Code>R8</p:Code><p:Name>n8</p:Name><p:Qty>8</p:Qty></p:Item><p:Item><p:Code>R9</p:Code><p:Name>n9</p:Name><p:Qty>9</p:Qty></p:Item><Item xmlns="urn:xp"><p:Code>R10</p:Code><p:Name>n10</p:Name><p:Qty>10</p:Qty></Item><p:Item><p:Code>R11</p:Code><p:Name>n11</p:Name><p:Qty>11</p:Qty></p:Item><p:Item><p:Code>R12</p:Code><p:Name>n12</p:Name><p:Qty>12</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,V.Name n5,V.Qty 5,T.OnInsert R5,S.OnAfterInsert R5,V.Name n6,V.Qty 6,T.OnInsert R6,S.OnAfterInsert R6,V.Name n7,V.Qty 7,T.OnInsert R7,S.OnAfterInsert R7,V.Name n8,V.Qty 8,T.OnInsert R8,S.OnAfterInsert R8,V.Name n9,V.Qty 9,T.OnInsert R9,S.OnAfterInsert R9,');
        Observer.Verify();
    end;

    [Test]
    procedure A_P3_f2_r1_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xp">n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure A_P3_f2_r1_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xp">n1</Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure A_P3_f2_r2_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><Name xmlns="urn:xp">n2</Name><p:Qty>2</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure A_P3_f2_r2_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><Name xmlns="urn:xp">n2</Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure A_P3_f2_r3_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><Name xmlns="urn:xp">n3</Name><p:Qty>3</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,');
        Observer.Verify();
    end;

    [Test]
    procedure A_P3_f2_r3_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><Name xmlns="urn:xp">n3</Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item><p:Item><p:Code>R5</p:Code><p:Name>n5</p:Name><p:Qty>5</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,');
        Observer.Verify();
    end;

    [Test]
    procedure A_P3_f2_r4_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><Name xmlns="urn:xp">n4</Name><p:Qty>4</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,');
        Observer.Verify();
    end;

    [Test]
    procedure A_P3_f2_r4_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><Name xmlns="urn:xp">n4</Name><p:Qty>4</p:Qty></p:Item><p:Item><p:Code>R5</p:Code><p:Name>n5</p:Name><p:Qty>5</p:Qty></p:Item><p:Item><p:Code>R6</p:Code><p:Name>n6</p:Name><p:Qty>6</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,');
        Observer.Verify();
    end;

    [Test]
    procedure A_P3_f2_r5_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item><p:Item><p:Code>R5</p:Code><Name xmlns="urn:xp">n5</Name><p:Qty>5</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,');
        Observer.Verify();
    end;

    [Test]
    procedure A_P3_f2_r5_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item><p:Item><p:Code>R5</p:Code><Name xmlns="urn:xp">n5</Name><p:Qty>5</p:Qty></p:Item><p:Item><p:Code>R6</p:Code><p:Name>n6</p:Name><p:Qty>6</p:Qty></p:Item><p:Item><p:Code>R7</p:Code><p:Name>n7</p:Name><p:Qty>7</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,');
        Observer.Verify();
    end;

    [Test]
    procedure A_P3_f2_r10_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item><p:Item><p:Code>R5</p:Code><p:Name>n5</p:Name><p:Qty>5</p:Qty></p:Item><p:Item><p:Code>R6</p:Code><p:Name>n6</p:Name><p:Qty>6</p:Qty></p:Item><p:Item><p:Code>R7</p:Code><p:Name>n7</p:Name><p:Qty>7</p:Qty></p:Item><p:Item><p:Code>R8</p:Code><p:Name>n8</p:Name><p:Qty>8</p:Qty></p:Item><p:Item><p:Code>R9</p:Code><p:Name>n9</p:Name><p:Qty>9</p:Qty></p:Item><p:Item><p:Code>R10</p:Code><Name xmlns="urn:xp">n10</Name><p:Qty>10</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,V.Name n5,V.Qty 5,T.OnInsert R5,S.OnAfterInsert R5,V.Name n6,V.Qty 6,T.OnInsert R6,S.OnAfterInsert R6,V.Name n7,V.Qty 7,T.OnInsert R7,S.OnAfterInsert R7,V.Name n8,V.Qty 8,T.OnInsert R8,S.OnAfterInsert R8,V.Name n9,V.Qty 9,T.OnInsert R9,S.OnAfterInsert R9,');
        Observer.Verify();
    end;

    [Test]
    procedure A_P3_f2_r10_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item><p:Item><p:Code>R5</p:Code><p:Name>n5</p:Name><p:Qty>5</p:Qty></p:Item><p:Item><p:Code>R6</p:Code><p:Name>n6</p:Name><p:Qty>6</p:Qty></p:Item><p:Item><p:Code>R7</p:Code><p:Name>n7</p:Name><p:Qty>7</p:Qty></p:Item><p:Item><p:Code>R8</p:Code><p:Name>n8</p:Name><p:Qty>8</p:Qty></p:Item><p:Item><p:Code>R9</p:Code><p:Name>n9</p:Name><p:Qty>9</p:Qty></p:Item><p:Item><p:Code>R10</p:Code><Name xmlns="urn:xp">n10</Name><p:Qty>10</p:Qty></p:Item><p:Item><p:Code>R11</p:Code><p:Name>n11</p:Name><p:Qty>11</p:Qty></p:Item><p:Item><p:Code>R12</p:Code><p:Name>n12</p:Name><p:Qty>12</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,V.Name n5,V.Qty 5,T.OnInsert R5,S.OnAfterInsert R5,V.Name n6,V.Qty 6,T.OnInsert R6,S.OnAfterInsert R6,V.Name n7,V.Qty 7,T.OnInsert R7,S.OnAfterInsert R7,V.Name n8,V.Qty 8,T.OnInsert R8,S.OnAfterInsert R8,V.Name n9,V.Qty 9,T.OnInsert R9,S.OnAfterInsert R9,');
        Observer.Verify();
    end;

    [Test]
    procedure A_P3_f3_r1_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><Qty xmlns="urn:xp">1</Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <Qty>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,');
        Observer.Verify();
    end;

    [Test]
    procedure A_P3_f3_r1_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><Qty xmlns="urn:xp">1</Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <Qty>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,');
        Observer.Verify();
    end;

    [Test]
    procedure A_P3_f3_r2_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><Qty xmlns="urn:xp">2</Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <Qty>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,');
        Observer.Verify();
    end;

    [Test]
    procedure A_P3_f3_r2_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><Qty xmlns="urn:xp">2</Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <Qty>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,');
        Observer.Verify();
    end;

    [Test]
    procedure A_P3_f3_r3_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><Qty xmlns="urn:xp">3</Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <Qty>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,');
        Observer.Verify();
    end;

    [Test]
    procedure A_P3_f3_r3_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><Qty xmlns="urn:xp">3</Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item><p:Item><p:Code>R5</p:Code><p:Name>n5</p:Name><p:Qty>5</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <Qty>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,');
        Observer.Verify();
    end;

    [Test]
    procedure A_P3_f3_r4_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><Qty xmlns="urn:xp">4</Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <Qty>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,');
        Observer.Verify();
    end;

    [Test]
    procedure A_P3_f3_r4_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><Qty xmlns="urn:xp">4</Qty></p:Item><p:Item><p:Code>R5</p:Code><p:Name>n5</p:Name><p:Qty>5</p:Qty></p:Item><p:Item><p:Code>R6</p:Code><p:Name>n6</p:Name><p:Qty>6</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <Qty>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,');
        Observer.Verify();
    end;

    [Test]
    procedure A_P3_f3_r5_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item><p:Item><p:Code>R5</p:Code><p:Name>n5</p:Name><Qty xmlns="urn:xp">5</Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <Qty>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,V.Name n5,');
        Observer.Verify();
    end;

    [Test]
    procedure A_P3_f3_r5_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item><p:Item><p:Code>R5</p:Code><p:Name>n5</p:Name><Qty xmlns="urn:xp">5</Qty></p:Item><p:Item><p:Code>R6</p:Code><p:Name>n6</p:Name><p:Qty>6</p:Qty></p:Item><p:Item><p:Code>R7</p:Code><p:Name>n7</p:Name><p:Qty>7</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <Qty>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,V.Name n5,');
        Observer.Verify();
    end;

    [Test]
    procedure A_P3_f3_r10_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item><p:Item><p:Code>R5</p:Code><p:Name>n5</p:Name><p:Qty>5</p:Qty></p:Item><p:Item><p:Code>R6</p:Code><p:Name>n6</p:Name><p:Qty>6</p:Qty></p:Item><p:Item><p:Code>R7</p:Code><p:Name>n7</p:Name><p:Qty>7</p:Qty></p:Item><p:Item><p:Code>R8</p:Code><p:Name>n8</p:Name><p:Qty>8</p:Qty></p:Item><p:Item><p:Code>R9</p:Code><p:Name>n9</p:Name><p:Qty>9</p:Qty></p:Item><p:Item><p:Code>R10</p:Code><p:Name>n10</p:Name><Qty xmlns="urn:xp">10</Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <Qty>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,V.Name n5,V.Qty 5,T.OnInsert R5,S.OnAfterInsert R5,V.Name n6,V.Qty 6,T.OnInsert R6,S.OnAfterInsert R6,V.Name n7,V.Qty 7,T.OnInsert R7,S.OnAfterInsert R7,V.Name n8,V.Qty 8,T.OnInsert R8,S.OnAfterInsert R8,V.Name n9,V.Qty 9,T.OnInsert R9,S.OnAfterInsert R9,V.Name n10,');
        Observer.Verify();
    end;

    [Test]
    procedure A_P3_f3_r10_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item><p:Item><p:Code>R5</p:Code><p:Name>n5</p:Name><p:Qty>5</p:Qty></p:Item><p:Item><p:Code>R6</p:Code><p:Name>n6</p:Name><p:Qty>6</p:Qty></p:Item><p:Item><p:Code>R7</p:Code><p:Name>n7</p:Name><p:Qty>7</p:Qty></p:Item><p:Item><p:Code>R8</p:Code><p:Name>n8</p:Name><p:Qty>8</p:Qty></p:Item><p:Item><p:Code>R9</p:Code><p:Name>n9</p:Name><p:Qty>9</p:Qty></p:Item><p:Item><p:Code>R10</p:Code><p:Name>n10</p:Name><Qty xmlns="urn:xp">10</Qty></p:Item><p:Item><p:Code>R11</p:Code><p:Name>n11</p:Name><p:Qty>11</p:Qty></p:Item><p:Item><p:Code>R12</p:Code><p:Name>n12</p:Name><p:Qty>12</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <Qty>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,V.Name n5,V.Qty 5,T.OnInsert R5,S.OnAfterInsert R5,V.Name n6,V.Qty 6,T.OnInsert R6,S.OnAfterInsert R6,V.Name n7,V.Qty 7,T.OnInsert R7,S.OnAfterInsert R7,V.Name n8,V.Qty 8,T.OnInsert R8,S.OnAfterInsert R8,V.Name n9,V.Qty 9,T.OnInsert R9,S.OnAfterInsert R9,V.Name n10,');
        Observer.Verify();
    end;

    [Test]
    procedure A_L3_tp_r1_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure A_L3_tp_r1_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;R3=n3:3:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,');
        Observer.Verify();
    end;

    [Test]
    procedure A_L3_tp_r2_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,');
        Observer.Verify();
    end;

    [Test]
    procedure A_L3_tp_r2_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;R3=n3:3:0;R4=n4:4:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,');
        Observer.Verify();
    end;

    [Test]
    procedure A_L3_tp_r3_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R3</Code><Name>n3</Name><Qty>3</Qty></Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;R3=n3:3:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,');
        Observer.Verify();
    end;

    [Test]
    procedure A_L3_tp_r3_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R3</Code><Name>n3</Name><Qty>3</Qty></Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item><p:Item><p:Code>R5</p:Code><p:Name>n5</p:Name><p:Qty>5</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;R3=n3:3:0;R4=n4:4:0;R5=n5:5:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,V.Name n5,V.Qty 5,T.OnInsert R5,S.OnAfterInsert R5,');
        Observer.Verify();
    end;

    [Test]
    procedure A_L3_tp_r4_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R4</Code><Name>n4</Name><Qty>4</Qty></Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;R3=n3:3:0;R4=n4:4:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,');
        Observer.Verify();
    end;

    [Test]
    procedure A_L3_tp_r4_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R4</Code><Name>n4</Name><Qty>4</Qty></Item><p:Item><p:Code>R5</p:Code><p:Name>n5</p:Name><p:Qty>5</p:Qty></p:Item><p:Item><p:Code>R6</p:Code><p:Name>n6</p:Name><p:Qty>6</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;R3=n3:3:0;R4=n4:4:0;R5=n5:5:0;R6=n6:6:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,V.Name n5,V.Qty 5,T.OnInsert R5,S.OnAfterInsert R5,V.Name n6,V.Qty 6,T.OnInsert R6,S.OnAfterInsert R6,');
        Observer.Verify();
    end;

    [Test]
    procedure A_L3_tp_r5_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R5</Code><Name>n5</Name><Qty>5</Qty></Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;R3=n3:3:0;R4=n4:4:0;R5=n5:5:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,V.Name n5,V.Qty 5,T.OnInsert R5,S.OnAfterInsert R5,');
        Observer.Verify();
    end;

    [Test]
    procedure A_L3_tp_r5_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R5</Code><Name>n5</Name><Qty>5</Qty></Item><p:Item><p:Code>R6</p:Code><p:Name>n6</p:Name><p:Qty>6</p:Qty></p:Item><p:Item><p:Code>R7</p:Code><p:Name>n7</p:Name><p:Qty>7</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;R3=n3:3:0;R4=n4:4:0;R5=n5:5:0;R6=n6:6:0;R7=n7:7:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,V.Name n5,V.Qty 5,T.OnInsert R5,S.OnAfterInsert R5,V.Name n6,V.Qty 6,T.OnInsert R6,S.OnAfterInsert R6,V.Name n7,V.Qty 7,T.OnInsert R7,S.OnAfterInsert R7,');
        Observer.Verify();
    end;

    [Test]
    procedure A_L3_tp_r10_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item><p:Item><p:Code>R5</p:Code><p:Name>n5</p:Name><p:Qty>5</p:Qty></p:Item><p:Item><p:Code>R6</p:Code><p:Name>n6</p:Name><p:Qty>6</p:Qty></p:Item><p:Item><p:Code>R7</p:Code><p:Name>n7</p:Name><p:Qty>7</p:Qty></p:Item><p:Item><p:Code>R8</p:Code><p:Name>n8</p:Name><p:Qty>8</p:Qty></p:Item><p:Item><p:Code>R9</p:Code><p:Name>n9</p:Name><p:Qty>9</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R10</Code><Name>n10</Name><Qty>10</Qty></Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R10=n10:10:0;R2=n2:2:0;R3=n3:3:0;R4=n4:4:0;R5=n5:5:0;R6=n6:6:0;R7=n7:7:0;R8=n8:8:0;R9=n9:9:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,V.Name n5,V.Qty 5,T.OnInsert R5,S.OnAfterInsert R5,V.Name n6,V.Qty 6,T.OnInsert R6,S.OnAfterInsert R6,V.Name n7,V.Qty 7,T.OnInsert R7,S.OnAfterInsert R7,V.Name n8,V.Qty 8,T.OnInsert R8,S.OnAfterInsert R8,V.Name n9,V.Qty 9,T.OnInsert R9,S.OnAfterInsert R9,V.Name n10,V.Qty 10,T.OnInsert R10,S.OnAfterInsert R10,');
        Observer.Verify();
    end;

    [Test]
    procedure A_L3_tp_r10_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item><p:Item><p:Code>R5</p:Code><p:Name>n5</p:Name><p:Qty>5</p:Qty></p:Item><p:Item><p:Code>R6</p:Code><p:Name>n6</p:Name><p:Qty>6</p:Qty></p:Item><p:Item><p:Code>R7</p:Code><p:Name>n7</p:Name><p:Qty>7</p:Qty></p:Item><p:Item><p:Code>R8</p:Code><p:Name>n8</p:Name><p:Qty>8</p:Qty></p:Item><p:Item><p:Code>R9</p:Code><p:Name>n9</p:Name><p:Qty>9</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R10</Code><Name>n10</Name><Qty>10</Qty></Item><p:Item><p:Code>R11</p:Code><p:Name>n11</p:Name><p:Qty>11</p:Qty></p:Item><p:Item><p:Code>R12</p:Code><p:Name>n12</p:Name><p:Qty>12</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R10=n10:10:0;R11=n11:11:0;R12=n12:12:0;R2=n2:2:0;R3=n3:3:0;R4=n4:4:0;R5=n5:5:0;R6=n6:6:0;R7=n7:7:0;R8=n8:8:0;R9=n9:9:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,V.Name n5,V.Qty 5,T.OnInsert R5,S.OnAfterInsert R5,V.Name n6,V.Qty 6,T.OnInsert R6,S.OnAfterInsert R6,V.Name n7,V.Qty 7,T.OnInsert R7,S.OnAfterInsert R7,V.Name n8,V.Qty 8,T.OnInsert R8,S.OnAfterInsert R8,V.Name n9,V.Qty 9,T.OnInsert R9,S.OnAfterInsert R9,V.Name n10,V.Qty 10,T.OnInsert R10,S.OnAfterInsert R10,V.Name n11,V.Qty 11,T.OnInsert R11,S.OnAfterInsert R11,V.Name n12,V.Qty 12,T.OnInsert R12,S.OnAfterInsert R12,');
        Observer.Verify();
    end;

    [Test]
    procedure A_L3_tpp_r1_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure A_L3_tpp_r1_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;R3=n3:3:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,');
        Observer.Verify();
    end;

    [Test]
    procedure A_L3_tpp_r2_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,');
        Observer.Verify();
    end;

    [Test]
    procedure A_L3_tpp_r2_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;R3=n3:3:0;R4=n4:4:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,');
        Observer.Verify();
    end;

    [Test]
    procedure A_L3_tpp_r3_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><Item xmlns="urn:xp"><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;R3=n3:3:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,');
        Observer.Verify();
    end;

    [Test]
    procedure A_L3_tpp_r3_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><Item xmlns="urn:xp"><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item><p:Item><p:Code>R5</p:Code><p:Name>n5</p:Name><p:Qty>5</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;R3=n3:3:0;R4=n4:4:0;R5=n5:5:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,V.Name n5,V.Qty 5,T.OnInsert R5,S.OnAfterInsert R5,');
        Observer.Verify();
    end;

    [Test]
    procedure A_L3_tpp_r4_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><Item xmlns="urn:xp"><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;R3=n3:3:0;R4=n4:4:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,');
        Observer.Verify();
    end;

    [Test]
    procedure A_L3_tpp_r4_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><Item xmlns="urn:xp"><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></Item><p:Item><p:Code>R5</p:Code><p:Name>n5</p:Name><p:Qty>5</p:Qty></p:Item><p:Item><p:Code>R6</p:Code><p:Name>n6</p:Name><p:Qty>6</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;R3=n3:3:0;R4=n4:4:0;R5=n5:5:0;R6=n6:6:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,V.Name n5,V.Qty 5,T.OnInsert R5,S.OnAfterInsert R5,V.Name n6,V.Qty 6,T.OnInsert R6,S.OnAfterInsert R6,');
        Observer.Verify();
    end;

    [Test]
    procedure A_L3_tpp_r5_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item><Item xmlns="urn:xp"><p:Code>R5</p:Code><p:Name>n5</p:Name><p:Qty>5</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;R3=n3:3:0;R4=n4:4:0;R5=n5:5:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,V.Name n5,V.Qty 5,T.OnInsert R5,S.OnAfterInsert R5,');
        Observer.Verify();
    end;

    [Test]
    procedure A_L3_tpp_r5_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item><Item xmlns="urn:xp"><p:Code>R5</p:Code><p:Name>n5</p:Name><p:Qty>5</p:Qty></Item><p:Item><p:Code>R6</p:Code><p:Name>n6</p:Name><p:Qty>6</p:Qty></p:Item><p:Item><p:Code>R7</p:Code><p:Name>n7</p:Name><p:Qty>7</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;R3=n3:3:0;R4=n4:4:0;R5=n5:5:0;R6=n6:6:0;R7=n7:7:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,V.Name n5,V.Qty 5,T.OnInsert R5,S.OnAfterInsert R5,V.Name n6,V.Qty 6,T.OnInsert R6,S.OnAfterInsert R6,V.Name n7,V.Qty 7,T.OnInsert R7,S.OnAfterInsert R7,');
        Observer.Verify();
    end;

    [Test]
    procedure A_L3_tpp_r10_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item><p:Item><p:Code>R5</p:Code><p:Name>n5</p:Name><p:Qty>5</p:Qty></p:Item><p:Item><p:Code>R6</p:Code><p:Name>n6</p:Name><p:Qty>6</p:Qty></p:Item><p:Item><p:Code>R7</p:Code><p:Name>n7</p:Name><p:Qty>7</p:Qty></p:Item><p:Item><p:Code>R8</p:Code><p:Name>n8</p:Name><p:Qty>8</p:Qty></p:Item><p:Item><p:Code>R9</p:Code><p:Name>n9</p:Name><p:Qty>9</p:Qty></p:Item><Item xmlns="urn:xp"><p:Code>R10</p:Code><p:Name>n10</p:Name><p:Qty>10</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R10=n10:10:0;R2=n2:2:0;R3=n3:3:0;R4=n4:4:0;R5=n5:5:0;R6=n6:6:0;R7=n7:7:0;R8=n8:8:0;R9=n9:9:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,V.Name n5,V.Qty 5,T.OnInsert R5,S.OnAfterInsert R5,V.Name n6,V.Qty 6,T.OnInsert R6,S.OnAfterInsert R6,V.Name n7,V.Qty 7,T.OnInsert R7,S.OnAfterInsert R7,V.Name n8,V.Qty 8,T.OnInsert R8,S.OnAfterInsert R8,V.Name n9,V.Qty 9,T.OnInsert R9,S.OnAfterInsert R9,V.Name n10,V.Qty 10,T.OnInsert R10,S.OnAfterInsert R10,');
        Observer.Verify();
    end;

    [Test]
    procedure A_L3_tpp_r10_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item><p:Item><p:Code>R5</p:Code><p:Name>n5</p:Name><p:Qty>5</p:Qty></p:Item><p:Item><p:Code>R6</p:Code><p:Name>n6</p:Name><p:Qty>6</p:Qty></p:Item><p:Item><p:Code>R7</p:Code><p:Name>n7</p:Name><p:Qty>7</p:Qty></p:Item><p:Item><p:Code>R8</p:Code><p:Name>n8</p:Name><p:Qty>8</p:Qty></p:Item><p:Item><p:Code>R9</p:Code><p:Name>n9</p:Name><p:Qty>9</p:Qty></p:Item><Item xmlns="urn:xp"><p:Code>R10</p:Code><p:Name>n10</p:Name><p:Qty>10</p:Qty></Item><p:Item><p:Code>R11</p:Code><p:Name>n11</p:Name><p:Qty>11</p:Qty></p:Item><p:Item><p:Code>R12</p:Code><p:Name>n12</p:Name><p:Qty>12</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R10=n10:10:0;R11=n11:11:0;R12=n12:12:0;R2=n2:2:0;R3=n3:3:0;R4=n4:4:0;R5=n5:5:0;R6=n6:6:0;R7=n7:7:0;R8=n8:8:0;R9=n9:9:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,V.Name n5,V.Qty 5,T.OnInsert R5,S.OnAfterInsert R5,V.Name n6,V.Qty 6,T.OnInsert R6,S.OnAfterInsert R6,V.Name n7,V.Qty 7,T.OnInsert R7,S.OnAfterInsert R7,V.Name n8,V.Qty 8,T.OnInsert R8,S.OnAfterInsert R8,V.Name n9,V.Qty 9,T.OnInsert R9,S.OnAfterInsert R9,V.Name n10,V.Qty 10,T.OnInsert R10,S.OnAfterInsert R10,V.Name n11,V.Qty 11,T.OnInsert R11,S.OnAfterInsert R11,V.Name n12,V.Qty 12,T.OnInsert R12,S.OnAfterInsert R12,');
        Observer.Verify();
    end;

    [Test]
    procedure A_L3_f2_r1_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xp">n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure A_L3_f2_r1_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xp">n1</Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;R3=n3:3:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,');
        Observer.Verify();
    end;

    [Test]
    procedure A_L3_f2_r2_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><Name xmlns="urn:xp">n2</Name><p:Qty>2</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,');
        Observer.Verify();
    end;

    [Test]
    procedure A_L3_f2_r2_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><Name xmlns="urn:xp">n2</Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;R3=n3:3:0;R4=n4:4:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,');
        Observer.Verify();
    end;

    [Test]
    procedure A_L3_f2_r3_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><Name xmlns="urn:xp">n3</Name><p:Qty>3</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;R3=n3:3:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,');
        Observer.Verify();
    end;

    [Test]
    procedure A_L3_f2_r3_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><Name xmlns="urn:xp">n3</Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item><p:Item><p:Code>R5</p:Code><p:Name>n5</p:Name><p:Qty>5</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;R3=n3:3:0;R4=n4:4:0;R5=n5:5:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,V.Name n5,V.Qty 5,T.OnInsert R5,S.OnAfterInsert R5,');
        Observer.Verify();
    end;

    [Test]
    procedure A_L3_f2_r4_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><Name xmlns="urn:xp">n4</Name><p:Qty>4</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;R3=n3:3:0;R4=n4:4:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,');
        Observer.Verify();
    end;

    [Test]
    procedure A_L3_f2_r4_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><Name xmlns="urn:xp">n4</Name><p:Qty>4</p:Qty></p:Item><p:Item><p:Code>R5</p:Code><p:Name>n5</p:Name><p:Qty>5</p:Qty></p:Item><p:Item><p:Code>R6</p:Code><p:Name>n6</p:Name><p:Qty>6</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;R3=n3:3:0;R4=n4:4:0;R5=n5:5:0;R6=n6:6:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,V.Name n5,V.Qty 5,T.OnInsert R5,S.OnAfterInsert R5,V.Name n6,V.Qty 6,T.OnInsert R6,S.OnAfterInsert R6,');
        Observer.Verify();
    end;

    [Test]
    procedure A_L3_f2_r5_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item><p:Item><p:Code>R5</p:Code><Name xmlns="urn:xp">n5</Name><p:Qty>5</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;R3=n3:3:0;R4=n4:4:0;R5=n5:5:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,V.Name n5,V.Qty 5,T.OnInsert R5,S.OnAfterInsert R5,');
        Observer.Verify();
    end;

    [Test]
    procedure A_L3_f2_r5_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item><p:Item><p:Code>R5</p:Code><Name xmlns="urn:xp">n5</Name><p:Qty>5</p:Qty></p:Item><p:Item><p:Code>R6</p:Code><p:Name>n6</p:Name><p:Qty>6</p:Qty></p:Item><p:Item><p:Code>R7</p:Code><p:Name>n7</p:Name><p:Qty>7</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;R3=n3:3:0;R4=n4:4:0;R5=n5:5:0;R6=n6:6:0;R7=n7:7:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,V.Name n5,V.Qty 5,T.OnInsert R5,S.OnAfterInsert R5,V.Name n6,V.Qty 6,T.OnInsert R6,S.OnAfterInsert R6,V.Name n7,V.Qty 7,T.OnInsert R7,S.OnAfterInsert R7,');
        Observer.Verify();
    end;

    [Test]
    procedure A_L3_f2_r10_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item><p:Item><p:Code>R5</p:Code><p:Name>n5</p:Name><p:Qty>5</p:Qty></p:Item><p:Item><p:Code>R6</p:Code><p:Name>n6</p:Name><p:Qty>6</p:Qty></p:Item><p:Item><p:Code>R7</p:Code><p:Name>n7</p:Name><p:Qty>7</p:Qty></p:Item><p:Item><p:Code>R8</p:Code><p:Name>n8</p:Name><p:Qty>8</p:Qty></p:Item><p:Item><p:Code>R9</p:Code><p:Name>n9</p:Name><p:Qty>9</p:Qty></p:Item><p:Item><p:Code>R10</p:Code><Name xmlns="urn:xp">n10</Name><p:Qty>10</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R10=n10:10:0;R2=n2:2:0;R3=n3:3:0;R4=n4:4:0;R5=n5:5:0;R6=n6:6:0;R7=n7:7:0;R8=n8:8:0;R9=n9:9:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,V.Name n5,V.Qty 5,T.OnInsert R5,S.OnAfterInsert R5,V.Name n6,V.Qty 6,T.OnInsert R6,S.OnAfterInsert R6,V.Name n7,V.Qty 7,T.OnInsert R7,S.OnAfterInsert R7,V.Name n8,V.Qty 8,T.OnInsert R8,S.OnAfterInsert R8,V.Name n9,V.Qty 9,T.OnInsert R9,S.OnAfterInsert R9,V.Name n10,V.Qty 10,T.OnInsert R10,S.OnAfterInsert R10,');
        Observer.Verify();
    end;

    [Test]
    procedure A_L3_f2_r10_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item><p:Item><p:Code>R5</p:Code><p:Name>n5</p:Name><p:Qty>5</p:Qty></p:Item><p:Item><p:Code>R6</p:Code><p:Name>n6</p:Name><p:Qty>6</p:Qty></p:Item><p:Item><p:Code>R7</p:Code><p:Name>n7</p:Name><p:Qty>7</p:Qty></p:Item><p:Item><p:Code>R8</p:Code><p:Name>n8</p:Name><p:Qty>8</p:Qty></p:Item><p:Item><p:Code>R9</p:Code><p:Name>n9</p:Name><p:Qty>9</p:Qty></p:Item><p:Item><p:Code>R10</p:Code><Name xmlns="urn:xp">n10</Name><p:Qty>10</p:Qty></p:Item><p:Item><p:Code>R11</p:Code><p:Name>n11</p:Name><p:Qty>11</p:Qty></p:Item><p:Item><p:Code>R12</p:Code><p:Name>n12</p:Name><p:Qty>12</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R10=n10:10:0;R11=n11:11:0;R12=n12:12:0;R2=n2:2:0;R3=n3:3:0;R4=n4:4:0;R5=n5:5:0;R6=n6:6:0;R7=n7:7:0;R8=n8:8:0;R9=n9:9:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,V.Name n5,V.Qty 5,T.OnInsert R5,S.OnAfterInsert R5,V.Name n6,V.Qty 6,T.OnInsert R6,S.OnAfterInsert R6,V.Name n7,V.Qty 7,T.OnInsert R7,S.OnAfterInsert R7,V.Name n8,V.Qty 8,T.OnInsert R8,S.OnAfterInsert R8,V.Name n9,V.Qty 9,T.OnInsert R9,S.OnAfterInsert R9,V.Name n10,V.Qty 10,T.OnInsert R10,S.OnAfterInsert R10,V.Name n11,V.Qty 11,T.OnInsert R11,S.OnAfterInsert R11,V.Name n12,V.Qty 12,T.OnInsert R12,S.OnAfterInsert R12,');
        Observer.Verify();
    end;

    [Test]
    procedure A_L3_f3_r1_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><Qty xmlns="urn:xp">1</Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure A_L3_f3_r1_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><Qty xmlns="urn:xp">1</Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;R3=n3:3:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,');
        Observer.Verify();
    end;

    [Test]
    procedure A_L3_f3_r2_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><Qty xmlns="urn:xp">2</Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,');
        Observer.Verify();
    end;

    [Test]
    procedure A_L3_f3_r2_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><Qty xmlns="urn:xp">2</Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;R3=n3:3:0;R4=n4:4:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,');
        Observer.Verify();
    end;

    [Test]
    procedure A_L3_f3_r3_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><Qty xmlns="urn:xp">3</Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;R3=n3:3:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,');
        Observer.Verify();
    end;

    [Test]
    procedure A_L3_f3_r3_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><Qty xmlns="urn:xp">3</Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item><p:Item><p:Code>R5</p:Code><p:Name>n5</p:Name><p:Qty>5</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;R3=n3:3:0;R4=n4:4:0;R5=n5:5:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,V.Name n5,V.Qty 5,T.OnInsert R5,S.OnAfterInsert R5,');
        Observer.Verify();
    end;

    [Test]
    procedure A_L3_f3_r4_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><Qty xmlns="urn:xp">4</Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;R3=n3:3:0;R4=n4:4:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,');
        Observer.Verify();
    end;

    [Test]
    procedure A_L3_f3_r4_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><Qty xmlns="urn:xp">4</Qty></p:Item><p:Item><p:Code>R5</p:Code><p:Name>n5</p:Name><p:Qty>5</p:Qty></p:Item><p:Item><p:Code>R6</p:Code><p:Name>n6</p:Name><p:Qty>6</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;R3=n3:3:0;R4=n4:4:0;R5=n5:5:0;R6=n6:6:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,V.Name n5,V.Qty 5,T.OnInsert R5,S.OnAfterInsert R5,V.Name n6,V.Qty 6,T.OnInsert R6,S.OnAfterInsert R6,');
        Observer.Verify();
    end;

    [Test]
    procedure A_L3_f3_r5_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item><p:Item><p:Code>R5</p:Code><p:Name>n5</p:Name><Qty xmlns="urn:xp">5</Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;R3=n3:3:0;R4=n4:4:0;R5=n5:5:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,V.Name n5,V.Qty 5,T.OnInsert R5,S.OnAfterInsert R5,');
        Observer.Verify();
    end;

    [Test]
    procedure A_L3_f3_r5_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item><p:Item><p:Code>R5</p:Code><p:Name>n5</p:Name><Qty xmlns="urn:xp">5</Qty></p:Item><p:Item><p:Code>R6</p:Code><p:Name>n6</p:Name><p:Qty>6</p:Qty></p:Item><p:Item><p:Code>R7</p:Code><p:Name>n7</p:Name><p:Qty>7</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;R3=n3:3:0;R4=n4:4:0;R5=n5:5:0;R6=n6:6:0;R7=n7:7:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,V.Name n5,V.Qty 5,T.OnInsert R5,S.OnAfterInsert R5,V.Name n6,V.Qty 6,T.OnInsert R6,S.OnAfterInsert R6,V.Name n7,V.Qty 7,T.OnInsert R7,S.OnAfterInsert R7,');
        Observer.Verify();
    end;

    [Test]
    procedure A_L3_f3_r10_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item><p:Item><p:Code>R5</p:Code><p:Name>n5</p:Name><p:Qty>5</p:Qty></p:Item><p:Item><p:Code>R6</p:Code><p:Name>n6</p:Name><p:Qty>6</p:Qty></p:Item><p:Item><p:Code>R7</p:Code><p:Name>n7</p:Name><p:Qty>7</p:Qty></p:Item><p:Item><p:Code>R8</p:Code><p:Name>n8</p:Name><p:Qty>8</p:Qty></p:Item><p:Item><p:Code>R9</p:Code><p:Name>n9</p:Name><p:Qty>9</p:Qty></p:Item><p:Item><p:Code>R10</p:Code><p:Name>n10</p:Name><Qty xmlns="urn:xp">10</Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R10=n10:10:0;R2=n2:2:0;R3=n3:3:0;R4=n4:4:0;R5=n5:5:0;R6=n6:6:0;R7=n7:7:0;R8=n8:8:0;R9=n9:9:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,V.Name n5,V.Qty 5,T.OnInsert R5,S.OnAfterInsert R5,V.Name n6,V.Qty 6,T.OnInsert R6,S.OnAfterInsert R6,V.Name n7,V.Qty 7,T.OnInsert R7,S.OnAfterInsert R7,V.Name n8,V.Qty 8,T.OnInsert R8,S.OnAfterInsert R8,V.Name n9,V.Qty 9,T.OnInsert R9,S.OnAfterInsert R9,V.Name n10,V.Qty 10,T.OnInsert R10,S.OnAfterInsert R10,');
        Observer.Verify();
    end;

    [Test]
    procedure A_L3_f3_r10_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item><p:Item><p:Code>R5</p:Code><p:Name>n5</p:Name><p:Qty>5</p:Qty></p:Item><p:Item><p:Code>R6</p:Code><p:Name>n6</p:Name><p:Qty>6</p:Qty></p:Item><p:Item><p:Code>R7</p:Code><p:Name>n7</p:Name><p:Qty>7</p:Qty></p:Item><p:Item><p:Code>R8</p:Code><p:Name>n8</p:Name><p:Qty>8</p:Qty></p:Item><p:Item><p:Code>R9</p:Code><p:Name>n9</p:Name><p:Qty>9</p:Qty></p:Item><p:Item><p:Code>R10</p:Code><p:Name>n10</p:Name><Qty xmlns="urn:xp">10</Qty></p:Item><p:Item><p:Code>R11</p:Code><p:Name>n11</p:Name><p:Qty>11</p:Qty></p:Item><p:Item><p:Code>R12</p:Code><p:Name>n12</p:Name><p:Qty>12</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R10=n10:10:0;R11=n11:11:0;R12=n12:12:0;R2=n2:2:0;R3=n3:3:0;R4=n4:4:0;R5=n5:5:0;R6=n6:6:0;R7=n7:7:0;R8=n8:8:0;R9=n9:9:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,V.Name n5,V.Qty 5,T.OnInsert R5,S.OnAfterInsert R5,V.Name n6,V.Qty 6,T.OnInsert R6,S.OnAfterInsert R6,V.Name n7,V.Qty 7,T.OnInsert R7,S.OnAfterInsert R7,V.Name n8,V.Qty 8,T.OnInsert R8,S.OnAfterInsert R8,V.Name n9,V.Qty 9,T.OnInsert R9,S.OnAfterInsert R9,V.Name n10,V.Qty 10,T.OnInsert R10,S.OnAfterInsert R10,V.Name n11,V.Qty 11,T.OnInsert R11,S.OnAfterInsert R11,V.Name n12,V.Qty 12,T.OnInsert R12,S.OnAfterInsert R12,');
        Observer.Verify();
    end;

}

codeunit 62921 "LT XpM Axis B1"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure B_P3_dup_pre0_ctl_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>S0</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The record in table LT XpM Item already exists. Identification fields and values: Code=''S0''|DB:RecordExists ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert S0,S.OnAfterInsert S0,');
        Observer.Verify();
    end;

    [Test]
    procedure B_P3_dup_pre0_ctl_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>S0</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The record in table LT XpM Item already exists. Identification fields and values: Code=''S0''|DB:RecordExists ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert S0,S.OnAfterInsert S0,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,');
        Observer.Verify();
    end;

    [Test]
    procedure B_P3_dup_pre0_tp_gap0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>S0</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert S0,S.OnAfterInsert S0,');
        Observer.Verify();
    end;

    [Test]
    procedure B_P3_dup_pre0_tp_gap2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>S0</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R4</Code><Name>n4</Name><Qty>4</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert S0,S.OnAfterInsert S0,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,');
        Observer.Verify();
    end;

    [Test]
    procedure B_P3_dup_pre0_f2_gap0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>S0</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><Name xmlns="urn:xp">n2</Name><p:Qty>2</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert S0,S.OnAfterInsert S0,');
        Observer.Verify();
    end;

    [Test]
    procedure B_P3_dup_pre0_f2_gap2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>S0</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><Name xmlns="urn:xp">n4</Name><p:Qty>4</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert S0,S.OnAfterInsert S0,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,');
        Observer.Verify();
    end;

    [Test]
    procedure B_P3_dup_pre1_ctl_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R1</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The record in table LT XpM Item already exists. Identification fields and values: Code=''R1''|DB:RecordExists ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure B_P3_dup_pre1_ctl_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R1</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The record in table LT XpM Item already exists. Identification fields and values: Code=''R1''|DB:RecordExists ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R1,S.OnAfterInsert R1,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,');
        Observer.Verify();
    end;

    [Test]
    procedure B_P3_dup_pre1_tp_gap0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R1</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R3</Code><Name>n3</Name><Qty>3</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure B_P3_dup_pre1_tp_gap2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R1</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R5</Code><Name>n5</Name><Qty>5</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R1,S.OnAfterInsert R1,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,');
        Observer.Verify();
    end;

    [Test]
    procedure B_P3_dup_pre1_f2_gap0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R1</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><Name xmlns="urn:xp">n3</Name><p:Qty>3</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure B_P3_dup_pre1_f2_gap2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R1</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item><p:Item><p:Code>R5</p:Code><Name xmlns="urn:xp">n5</Name><p:Qty>5</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R1,S.OnAfterInsert R1,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,');
        Observer.Verify();
    end;

    [Test]
    procedure B_P3_conv_pre0_ctl_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>abc</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The value "abc" can''t be evaluated into type Integer.|Evaluate ## rows=S0=s:0:0; ## trace=V.Name n1,');
        Observer.Verify();
    end;

    [Test]
    procedure B_P3_conv_pre0_ctl_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>abc</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The value "abc" can''t be evaluated into type Integer.|Evaluate ## rows=S0=s:0:0; ## trace=V.Name n1,');
        Observer.Verify();
    end;

    [Test]
    procedure B_P3_conv_pre0_tp_gap0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>abc</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The value "abc" can''t be evaluated into type Integer.|Evaluate ## rows=S0=s:0:0; ## trace=V.Name n1,');
        Observer.Verify();
    end;

    [Test]
    procedure B_P3_conv_pre0_tp_gap2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>abc</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R4</Code><Name>n4</Name><Qty>4</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The value "abc" can''t be evaluated into type Integer.|Evaluate ## rows=S0=s:0:0; ## trace=V.Name n1,');
        Observer.Verify();
    end;

    [Test]
    procedure B_P3_conv_pre0_f2_gap0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>abc</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><Name xmlns="urn:xp">n2</Name><p:Qty>2</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The value "abc" can''t be evaluated into type Integer.|Evaluate ## rows=S0=s:0:0; ## trace=V.Name n1,');
        Observer.Verify();
    end;

    [Test]
    procedure B_P3_conv_pre0_f2_gap2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>abc</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><Name xmlns="urn:xp">n4</Name><p:Qty>4</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The value "abc" can''t be evaluated into type Integer.|Evaluate ## rows=S0=s:0:0; ## trace=V.Name n1,');
        Observer.Verify();
    end;

    [Test]
    procedure B_P3_conv_pre1_ctl_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>abc</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The value "abc" can''t be evaluated into type Integer.|Evaluate ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,');
        Observer.Verify();
    end;

    [Test]
    procedure B_P3_conv_pre1_ctl_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>abc</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The value "abc" can''t be evaluated into type Integer.|Evaluate ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,');
        Observer.Verify();
    end;

    [Test]
    procedure B_P3_conv_pre1_tp_gap0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>abc</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R3</Code><Name>n3</Name><Qty>3</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The value "abc" can''t be evaluated into type Integer.|Evaluate ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,');
        Observer.Verify();
    end;

    [Test]
    procedure B_P3_conv_pre1_tp_gap2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>abc</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R5</Code><Name>n5</Name><Qty>5</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The value "abc" can''t be evaluated into type Integer.|Evaluate ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,');
        Observer.Verify();
    end;

    [Test]
    procedure B_P3_conv_pre1_f2_gap0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>abc</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><Name xmlns="urn:xp">n3</Name><p:Qty>3</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The value "abc" can''t be evaluated into type Integer.|Evaluate ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,');
        Observer.Verify();
    end;

    [Test]
    procedure B_P3_conv_pre1_f2_gap2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>abc</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item><p:Item><p:Code>R5</p:Code><Name xmlns="urn:xp">n5</Name><p:Qty>5</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The value "abc" can''t be evaluated into type Integer.|Evaluate ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,');
        Observer.Verify();
    end;

    [Test]
    procedure B_P3_same_dupkey_tp()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R1</Code><Name>n2</Name><Qty>2</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure B_P3_same_conv_f3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><Qty xmlns="urn:xp">abc</Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <Qty>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,');
        Observer.Verify();
    end;

    [Test]
    procedure B_P3_same_conv_tp()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R2</Code><Name>n2</Name><Qty>abc</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure B_L3_dup_pre0_ctl_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>S0</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The record in table LT XpM Item already exists. Identification fields and values: Code=''S0''|DB:RecordExists ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert S0,S.OnAfterInsert S0,');
        Observer.Verify();
    end;

    [Test]
    procedure B_L3_dup_pre0_ctl_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>S0</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The record in table LT XpM Item already exists. Identification fields and values: Code=''S0''|DB:RecordExists ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert S0,S.OnAfterInsert S0,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,');
        Observer.Verify();
    end;

    [Test]
    procedure B_L3_dup_pre0_tp_gap0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>S0</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The record in table LT XpM Item already exists. Identification fields and values: Code=''S0''|DB:RecordExists ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert S0,S.OnAfterInsert S0,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,');
        Observer.Verify();
    end;

    [Test]
    procedure B_L3_dup_pre0_tp_gap2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>S0</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R4</Code><Name>n4</Name><Qty>4</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The record in table LT XpM Item already exists. Identification fields and values: Code=''S0''|DB:RecordExists ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert S0,S.OnAfterInsert S0,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,');
        Observer.Verify();
    end;

    [Test]
    procedure B_L3_dup_pre0_f2_gap0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>S0</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><Name xmlns="urn:xp">n2</Name><p:Qty>2</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The record in table LT XpM Item already exists. Identification fields and values: Code=''S0''|DB:RecordExists ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert S0,S.OnAfterInsert S0,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,');
        Observer.Verify();
    end;

    [Test]
    procedure B_L3_dup_pre0_f2_gap2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>S0</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><Name xmlns="urn:xp">n4</Name><p:Qty>4</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The record in table LT XpM Item already exists. Identification fields and values: Code=''S0''|DB:RecordExists ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert S0,S.OnAfterInsert S0,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,');
        Observer.Verify();
    end;

    [Test]
    procedure B_L3_dup_pre1_ctl_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R1</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The record in table LT XpM Item already exists. Identification fields and values: Code=''R1''|DB:RecordExists ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure B_L3_dup_pre1_ctl_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R1</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The record in table LT XpM Item already exists. Identification fields and values: Code=''R1''|DB:RecordExists ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R1,S.OnAfterInsert R1,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,');
        Observer.Verify();
    end;

    [Test]
    procedure B_L3_dup_pre1_tp_gap0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R1</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R3</Code><Name>n3</Name><Qty>3</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The record in table LT XpM Item already exists. Identification fields and values: Code=''R1''|DB:RecordExists ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R1,S.OnAfterInsert R1,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,');
        Observer.Verify();
    end;

    [Test]
    procedure B_L3_dup_pre1_tp_gap2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R1</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R5</Code><Name>n5</Name><Qty>5</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The record in table LT XpM Item already exists. Identification fields and values: Code=''R1''|DB:RecordExists ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R1,S.OnAfterInsert R1,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,V.Name n5,V.Qty 5,T.OnInsert R5,');
        Observer.Verify();
    end;

    [Test]
    procedure B_L3_dup_pre1_f2_gap0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R1</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><Name xmlns="urn:xp">n3</Name><p:Qty>3</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The record in table LT XpM Item already exists. Identification fields and values: Code=''R1''|DB:RecordExists ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R1,S.OnAfterInsert R1,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,');
        Observer.Verify();
    end;

    [Test]
    procedure B_L3_dup_pre1_f2_gap2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R1</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item><p:Item><p:Code>R5</p:Code><Name xmlns="urn:xp">n5</Name><p:Qty>5</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The record in table LT XpM Item already exists. Identification fields and values: Code=''R1''|DB:RecordExists ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R1,S.OnAfterInsert R1,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,V.Name n5,V.Qty 5,T.OnInsert R5,');
        Observer.Verify();
    end;

    [Test]
    procedure B_L3_conv_pre0_ctl_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>abc</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The value "abc" can''t be evaluated into type Integer.|Evaluate ## rows=S0=s:0:0; ## trace=V.Name n1,');
        Observer.Verify();
    end;

    [Test]
    procedure B_L3_conv_pre0_ctl_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>abc</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The value "abc" can''t be evaluated into type Integer.|Evaluate ## rows=S0=s:0:0; ## trace=V.Name n1,');
        Observer.Verify();
    end;

    [Test]
    procedure B_L3_conv_pre0_tp_gap0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>abc</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The value "abc" can''t be evaluated into type Integer.|Evaluate ## rows=S0=s:0:0; ## trace=V.Name n1,');
        Observer.Verify();
    end;

    [Test]
    procedure B_L3_conv_pre0_tp_gap2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>abc</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R4</Code><Name>n4</Name><Qty>4</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The value "abc" can''t be evaluated into type Integer.|Evaluate ## rows=S0=s:0:0; ## trace=V.Name n1,');
        Observer.Verify();
    end;

    [Test]
    procedure B_L3_conv_pre0_f2_gap0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>abc</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><Name xmlns="urn:xp">n2</Name><p:Qty>2</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The value "abc" can''t be evaluated into type Integer.|Evaluate ## rows=S0=s:0:0; ## trace=V.Name n1,');
        Observer.Verify();
    end;

    [Test]
    procedure B_L3_conv_pre0_f2_gap2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>abc</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><Name xmlns="urn:xp">n4</Name><p:Qty>4</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The value "abc" can''t be evaluated into type Integer.|Evaluate ## rows=S0=s:0:0; ## trace=V.Name n1,');
        Observer.Verify();
    end;

    [Test]
    procedure B_L3_conv_pre1_ctl_t0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>abc</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The value "abc" can''t be evaluated into type Integer.|Evaluate ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,');
        Observer.Verify();
    end;

    [Test]
    procedure B_L3_conv_pre1_ctl_t2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>abc</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The value "abc" can''t be evaluated into type Integer.|Evaluate ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,');
        Observer.Verify();
    end;

    [Test]
    procedure B_L3_conv_pre1_tp_gap0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>abc</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R3</Code><Name>n3</Name><Qty>3</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The value "abc" can''t be evaluated into type Integer.|Evaluate ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,');
        Observer.Verify();
    end;

    [Test]
    procedure B_L3_conv_pre1_tp_gap2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>abc</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R5</Code><Name>n5</Name><Qty>5</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The value "abc" can''t be evaluated into type Integer.|Evaluate ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,');
        Observer.Verify();
    end;

    [Test]
    procedure B_L3_conv_pre1_f2_gap0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>abc</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><Name xmlns="urn:xp">n3</Name><p:Qty>3</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The value "abc" can''t be evaluated into type Integer.|Evaluate ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,');
        Observer.Verify();
    end;

    [Test]
    procedure B_L3_conv_pre1_f2_gap2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>abc</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item><p:Item><p:Code>R5</p:Code><Name xmlns="urn:xp">n5</Name><p:Qty>5</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The value "abc" can''t be evaluated into type Integer.|Evaluate ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,');
        Observer.Verify();
    end;

    [Test]
    procedure B_L3_same_dupkey_tp()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R1</Code><Name>n2</Name><Qty>2</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The record in table LT XpM Item already exists. Identification fields and values: Code=''R1''|DB:RecordExists ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure B_L3_same_conv_f3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><Qty xmlns="urn:xp">abc</Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The value "abc" can''t be evaluated into type Integer.|Evaluate ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,');
        Observer.Verify();
    end;

    [Test]
    procedure B_L3_same_conv_tp()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R2</Code><Name>n2</Name><Qty>abc</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The value "abc" can''t be evaluated into type Integer.|Evaluate ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,');
        Observer.Verify();
    end;

}

codeunit 62922 "LT XpM Axis C1"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure C_P1_tp_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62890, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><Code>R1</Code></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure C_P1_tp_r3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62890, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code></p:Item><p:Item><p:Code>R2</p:Code></p:Item><Item xmlns="urn:xp"><Code>R3</Code></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,S.OnAfterInsert R1,T.OnInsert R2,S.OnAfterInsert R2,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P1_tpp_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62890, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><p:Code>R1</p:Code></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure C_P1_tpp_r3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62890, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code></p:Item><p:Item><p:Code>R2</p:Code></p:Item><Item xmlns="urn:xp"><p:Code>R3</p:Code></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=T.OnInsert R1,S.OnAfterInsert R1,T.OnInsert R2,S.OnAfterInsert R2,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P1_f1_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62890, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><Code xmlns="urn:xp">R1</Code></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Code> is expected by Min Occurs value: Once. Element received: <Code>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure C_P1_f1_r3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62890, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code></p:Item><p:Item><p:Code>R2</p:Code></p:Item><p:Item><Code xmlns="urn:xp">R3</Code></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Code> is expected by Min Occurs value: Once. Element received: <Code>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=T.OnInsert R1,S.OnAfterInsert R1,T.OnInsert R2,S.OnAfterInsert R2,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P2_tp_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62891, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure C_P2_tp_r3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62891, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name></p:Item><Item xmlns="urn:xp"><Code>R3</Code><Name>n3</Name></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,T.OnInsert R2,S.OnAfterInsert R2,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P2_tpp_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62891, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><p:Code>R1</p:Code><p:Name>n1</p:Name></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure C_P2_tpp_r3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62891, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name></p:Item><Item xmlns="urn:xp"><p:Code>R3</p:Code><p:Name>n3</p:Name></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,T.OnInsert R2,S.OnAfterInsert R2,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P2_f1_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62891, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><Code xmlns="urn:xp">R1</Code><p:Name>n1</p:Name></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Code> is expected by Min Occurs value: Once. Element received: <Code>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure C_P2_f1_r3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62891, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name></p:Item><p:Item><Code xmlns="urn:xp">R3</Code><p:Name>n3</p:Name></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Code> is expected by Min Occurs value: Once. Element received: <Code>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,T.OnInsert R2,S.OnAfterInsert R2,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P2_f2_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62891, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xp">n1</Name></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure C_P2_f2_r3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62891, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name></p:Item><p:Item><p:Code>R3</p:Code><Name xmlns="urn:xp">n3</Name></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,T.OnInsert R2,S.OnAfterInsert R2,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P3_tp_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure C_P3_tp_r3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R3</Code><Name>n3</Name><Qty>3</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P3_tpp_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure C_P3_tpp_r3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><Item xmlns="urn:xp"><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P3_f1_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><Code xmlns="urn:xp">R1</Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Code> is expected by Min Occurs value: Once. Element received: <Code>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure C_P3_f1_r3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><Code xmlns="urn:xp">R3</Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Code> is expected by Min Occurs value: Once. Element received: <Code>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P3_f2_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xp">n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure C_P3_f2_r3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><Name xmlns="urn:xp">n3</Name><p:Qty>3</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P3_f3_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><Qty xmlns="urn:xp">1</Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <Qty>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P3_f3_r3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><Qty xmlns="urn:xp">3</Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <Qty>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P4_tp_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62893, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty><Amount>1.5</Amount></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure C_P4_tp_r3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62893, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty><p:Amount>2.5</p:Amount></p:Item><Item xmlns="urn:xp"><Code>R3</Code><Name>n3</Name><Qty>3</Qty><Amount>3.5</Amount></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P4_tpp_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62893, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure C_P4_tpp_r3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62893, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty><p:Amount>2.5</p:Amount></p:Item><Item xmlns="urn:xp"><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty><p:Amount>3.5</p:Amount></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P4_f1_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62893, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><Code xmlns="urn:xp">R1</Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Code> is expected by Min Occurs value: Once. Element received: <Code>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure C_P4_f1_r3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62893, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty><p:Amount>2.5</p:Amount></p:Item><p:Item><Code xmlns="urn:xp">R3</Code><p:Name>n3</p:Name><p:Qty>3</p:Qty><p:Amount>3.5</p:Amount></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Code> is expected by Min Occurs value: Once. Element received: <Code>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P4_f2_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62893, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xp">n1</Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure C_P4_f2_r3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62893, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty><p:Amount>2.5</p:Amount></p:Item><p:Item><p:Code>R3</p:Code><Name xmlns="urn:xp">n3</Name><p:Qty>3</p:Qty><p:Amount>3.5</p:Amount></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P4_f3_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62893, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><Qty xmlns="urn:xp">1</Qty><p:Amount>1.5</p:Amount></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <Qty>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P4_f3_r3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62893, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty><p:Amount>2.5</p:Amount></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><Qty xmlns="urn:xp">3</Qty><p:Amount>3.5</p:Amount></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <Qty>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P4_f4_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62893, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><Amount xmlns="urn:xp">1.5</Amount></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Amount> is expected by Min Occurs value: Once. Element received: <Amount>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P4_f4_r3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62893, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty><p:Amount>2.5</p:Amount></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty><Amount xmlns="urn:xp">3.5</Amount></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Amount> is expected by Min Occurs value: Once. Element received: <Amount>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P5_tp_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62894, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty><Amount>1.5</Amount><F5>a1</F5></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure C_P5_tp_r3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62894, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount><p:F5>a1</p:F5></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty><p:Amount>2.5</p:Amount><p:F5>a2</p:F5></p:Item><Item xmlns="urn:xp"><Code>R3</Code><Name>n3</Name><Qty>3</Qty><Amount>3.5</Amount><F5>a3</F5></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P5_tpp_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62894, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount><p:F5>a1</p:F5></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure C_P5_tpp_r3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62894, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount><p:F5>a1</p:F5></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty><p:Amount>2.5</p:Amount><p:F5>a2</p:F5></p:Item><Item xmlns="urn:xp"><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty><p:Amount>3.5</p:Amount><p:F5>a3</p:F5></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P5_f1_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62894, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><Code xmlns="urn:xp">R1</Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount><p:F5>a1</p:F5></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Code> is expected by Min Occurs value: Once. Element received: <Code>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure C_P5_f1_r3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62894, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount><p:F5>a1</p:F5></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty><p:Amount>2.5</p:Amount><p:F5>a2</p:F5></p:Item><p:Item><Code xmlns="urn:xp">R3</Code><p:Name>n3</p:Name><p:Qty>3</p:Qty><p:Amount>3.5</p:Amount><p:F5>a3</p:F5></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Code> is expected by Min Occurs value: Once. Element received: <Code>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P5_f2_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62894, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xp">n1</Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount><p:F5>a1</p:F5></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure C_P5_f2_r3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62894, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount><p:F5>a1</p:F5></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty><p:Amount>2.5</p:Amount><p:F5>a2</p:F5></p:Item><p:Item><p:Code>R3</p:Code><Name xmlns="urn:xp">n3</Name><p:Qty>3</p:Qty><p:Amount>3.5</p:Amount><p:F5>a3</p:F5></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P5_f3_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62894, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><Qty xmlns="urn:xp">1</Qty><p:Amount>1.5</p:Amount><p:F5>a1</p:F5></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <Qty>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P5_f3_r3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62894, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount><p:F5>a1</p:F5></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty><p:Amount>2.5</p:Amount><p:F5>a2</p:F5></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><Qty xmlns="urn:xp">3</Qty><p:Amount>3.5</p:Amount><p:F5>a3</p:F5></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <Qty>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P5_f4_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62894, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><Amount xmlns="urn:xp">1.5</Amount><p:F5>a1</p:F5></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Amount> is expected by Min Occurs value: Once. Element received: <Amount>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P5_f4_r3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62894, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount><p:F5>a1</p:F5></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty><p:Amount>2.5</p:Amount><p:F5>a2</p:F5></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty><Amount xmlns="urn:xp">3.5</Amount><p:F5>a3</p:F5></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Amount> is expected by Min Occurs value: Once. Element received: <Amount>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P5_f5_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62894, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount><F5 xmlns="urn:xp">a1</F5></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <F5> is expected by Min Occurs value: Once. Element received: <F5>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P5_f5_r3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62894, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount><p:F5>a1</p:F5></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty><p:Amount>2.5</p:Amount><p:F5>a2</p:F5></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty><p:Amount>3.5</p:Amount><F5 xmlns="urn:xp">a3</F5></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <F5> is expected by Min Occurs value: Once. Element received: <F5>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P6_tp_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62895, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty><Amount>1.5</Amount><F5>a1</F5><F6>b1</F6></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure C_P6_tp_r3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62895, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount><p:F5>a1</p:F5><p:F6>b1</p:F6></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty><p:Amount>2.5</p:Amount><p:F5>a2</p:F5><p:F6>b2</p:F6></p:Item><Item xmlns="urn:xp"><Code>R3</Code><Name>n3</Name><Qty>3</Qty><Amount>3.5</Amount><F5>a3</F5><F6>b3</F6></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P6_tpp_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62895, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount><p:F5>a1</p:F5><p:F6>b1</p:F6></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure C_P6_tpp_r3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62895, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount><p:F5>a1</p:F5><p:F6>b1</p:F6></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty><p:Amount>2.5</p:Amount><p:F5>a2</p:F5><p:F6>b2</p:F6></p:Item><Item xmlns="urn:xp"><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty><p:Amount>3.5</p:Amount><p:F5>a3</p:F5><p:F6>b3</p:F6></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P6_f1_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62895, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><Code xmlns="urn:xp">R1</Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount><p:F5>a1</p:F5><p:F6>b1</p:F6></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Code> is expected by Min Occurs value: Once. Element received: <Code>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure C_P6_f1_r3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62895, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount><p:F5>a1</p:F5><p:F6>b1</p:F6></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty><p:Amount>2.5</p:Amount><p:F5>a2</p:F5><p:F6>b2</p:F6></p:Item><p:Item><Code xmlns="urn:xp">R3</Code><p:Name>n3</p:Name><p:Qty>3</p:Qty><p:Amount>3.5</p:Amount><p:F5>a3</p:F5><p:F6>b3</p:F6></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Code> is expected by Min Occurs value: Once. Element received: <Code>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P6_f2_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62895, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xp">n1</Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount><p:F5>a1</p:F5><p:F6>b1</p:F6></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure C_P6_f2_r3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62895, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount><p:F5>a1</p:F5><p:F6>b1</p:F6></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty><p:Amount>2.5</p:Amount><p:F5>a2</p:F5><p:F6>b2</p:F6></p:Item><p:Item><p:Code>R3</p:Code><Name xmlns="urn:xp">n3</Name><p:Qty>3</p:Qty><p:Amount>3.5</p:Amount><p:F5>a3</p:F5><p:F6>b3</p:F6></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P6_f3_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62895, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><Qty xmlns="urn:xp">1</Qty><p:Amount>1.5</p:Amount><p:F5>a1</p:F5><p:F6>b1</p:F6></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <Qty>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P6_f3_r3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62895, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount><p:F5>a1</p:F5><p:F6>b1</p:F6></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty><p:Amount>2.5</p:Amount><p:F5>a2</p:F5><p:F6>b2</p:F6></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><Qty xmlns="urn:xp">3</Qty><p:Amount>3.5</p:Amount><p:F5>a3</p:F5><p:F6>b3</p:F6></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <Qty>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P6_f4_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62895, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><Amount xmlns="urn:xp">1.5</Amount><p:F5>a1</p:F5><p:F6>b1</p:F6></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Amount> is expected by Min Occurs value: Once. Element received: <Amount>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P6_f4_r3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62895, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount><p:F5>a1</p:F5><p:F6>b1</p:F6></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty><p:Amount>2.5</p:Amount><p:F5>a2</p:F5><p:F6>b2</p:F6></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty><Amount xmlns="urn:xp">3.5</Amount><p:F5>a3</p:F5><p:F6>b3</p:F6></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Amount> is expected by Min Occurs value: Once. Element received: <Amount>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P6_f5_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62895, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount><F5 xmlns="urn:xp">a1</F5><p:F6>b1</p:F6></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <F5> is expected by Min Occurs value: Once. Element received: <F5>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P6_f5_r3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62895, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount><p:F5>a1</p:F5><p:F6>b1</p:F6></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty><p:Amount>2.5</p:Amount><p:F5>a2</p:F5><p:F6>b2</p:F6></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty><p:Amount>3.5</p:Amount><F5 xmlns="urn:xp">a3</F5><p:F6>b3</p:F6></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <F5> is expected by Min Occurs value: Once. Element received: <F5>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P6_f6_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62895, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount><p:F5>a1</p:F5><F6 xmlns="urn:xp">b1</F6></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <F6> is expected by Min Occurs value: Once. Element received: <F6>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P6_f6_r3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62895, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount><p:F5>a1</p:F5><p:F6>b1</p:F6></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty><p:Amount>2.5</p:Amount><p:F5>a2</p:F5><p:F6>b2</p:F6></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty><p:Amount>3.5</p:Amount><p:F5>a3</p:F5><F6 xmlns="urn:xp">b3</F6></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <F6> is expected by Min Occurs value: Once. Element received: <F6>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P8_tp_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62896, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty><Amount>1.5</Amount><F5>a1</F5><F6>b1</F6><F7>c1</F7><F8>d1</F8></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure C_P8_tp_r3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62896, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount><p:F5>a1</p:F5><p:F6>b1</p:F6><p:F7>c1</p:F7><p:F8>d1</p:F8></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty><p:Amount>2.5</p:Amount><p:F5>a2</p:F5><p:F6>b2</p:F6><p:F7>c2</p:F7><p:F8>d2</p:F8></p:Item><Item xmlns="urn:xp"><Code>R3</Code><Name>n3</Name><Qty>3</Qty><Amount>3.5</Amount><F5>a3</F5><F6>b3</F6><F7>c3</F7><F8>d3</F8></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P8_tpp_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62896, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount><p:F5>a1</p:F5><p:F6>b1</p:F6><p:F7>c1</p:F7><p:F8>d1</p:F8></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure C_P8_tpp_r3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62896, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount><p:F5>a1</p:F5><p:F6>b1</p:F6><p:F7>c1</p:F7><p:F8>d1</p:F8></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty><p:Amount>2.5</p:Amount><p:F5>a2</p:F5><p:F6>b2</p:F6><p:F7>c2</p:F7><p:F8>d2</p:F8></p:Item><Item xmlns="urn:xp"><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty><p:Amount>3.5</p:Amount><p:F5>a3</p:F5><p:F6>b3</p:F6><p:F7>c3</p:F7><p:F8>d3</p:F8></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P8_f1_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62896, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><Code xmlns="urn:xp">R1</Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount><p:F5>a1</p:F5><p:F6>b1</p:F6><p:F7>c1</p:F7><p:F8>d1</p:F8></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Code> is expected by Min Occurs value: Once. Element received: <Code>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure C_P8_f1_r3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62896, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount><p:F5>a1</p:F5><p:F6>b1</p:F6><p:F7>c1</p:F7><p:F8>d1</p:F8></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty><p:Amount>2.5</p:Amount><p:F5>a2</p:F5><p:F6>b2</p:F6><p:F7>c2</p:F7><p:F8>d2</p:F8></p:Item><p:Item><Code xmlns="urn:xp">R3</Code><p:Name>n3</p:Name><p:Qty>3</p:Qty><p:Amount>3.5</p:Amount><p:F5>a3</p:F5><p:F6>b3</p:F6><p:F7>c3</p:F7><p:F8>d3</p:F8></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Code> is expected by Min Occurs value: Once. Element received: <Code>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P8_f2_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62896, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xp">n1</Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount><p:F5>a1</p:F5><p:F6>b1</p:F6><p:F7>c1</p:F7><p:F8>d1</p:F8></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure C_P8_f2_r3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62896, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount><p:F5>a1</p:F5><p:F6>b1</p:F6><p:F7>c1</p:F7><p:F8>d1</p:F8></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty><p:Amount>2.5</p:Amount><p:F5>a2</p:F5><p:F6>b2</p:F6><p:F7>c2</p:F7><p:F8>d2</p:F8></p:Item><p:Item><p:Code>R3</p:Code><Name xmlns="urn:xp">n3</Name><p:Qty>3</p:Qty><p:Amount>3.5</p:Amount><p:F5>a3</p:F5><p:F6>b3</p:F6><p:F7>c3</p:F7><p:F8>d3</p:F8></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P8_f3_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62896, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><Qty xmlns="urn:xp">1</Qty><p:Amount>1.5</p:Amount><p:F5>a1</p:F5><p:F6>b1</p:F6><p:F7>c1</p:F7><p:F8>d1</p:F8></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <Qty>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P8_f3_r3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62896, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount><p:F5>a1</p:F5><p:F6>b1</p:F6><p:F7>c1</p:F7><p:F8>d1</p:F8></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty><p:Amount>2.5</p:Amount><p:F5>a2</p:F5><p:F6>b2</p:F6><p:F7>c2</p:F7><p:F8>d2</p:F8></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><Qty xmlns="urn:xp">3</Qty><p:Amount>3.5</p:Amount><p:F5>a3</p:F5><p:F6>b3</p:F6><p:F7>c3</p:F7><p:F8>d3</p:F8></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <Qty>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P8_f4_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62896, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><Amount xmlns="urn:xp">1.5</Amount><p:F5>a1</p:F5><p:F6>b1</p:F6><p:F7>c1</p:F7><p:F8>d1</p:F8></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Amount> is expected by Min Occurs value: Once. Element received: <Amount>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P8_f4_r3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62896, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount><p:F5>a1</p:F5><p:F6>b1</p:F6><p:F7>c1</p:F7><p:F8>d1</p:F8></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty><p:Amount>2.5</p:Amount><p:F5>a2</p:F5><p:F6>b2</p:F6><p:F7>c2</p:F7><p:F8>d2</p:F8></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty><Amount xmlns="urn:xp">3.5</Amount><p:F5>a3</p:F5><p:F6>b3</p:F6><p:F7>c3</p:F7><p:F8>d3</p:F8></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Amount> is expected by Min Occurs value: Once. Element received: <Amount>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P8_f5_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62896, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount><F5 xmlns="urn:xp">a1</F5><p:F6>b1</p:F6><p:F7>c1</p:F7><p:F8>d1</p:F8></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <F5> is expected by Min Occurs value: Once. Element received: <F5>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P8_f5_r3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62896, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount><p:F5>a1</p:F5><p:F6>b1</p:F6><p:F7>c1</p:F7><p:F8>d1</p:F8></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty><p:Amount>2.5</p:Amount><p:F5>a2</p:F5><p:F6>b2</p:F6><p:F7>c2</p:F7><p:F8>d2</p:F8></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty><p:Amount>3.5</p:Amount><F5 xmlns="urn:xp">a3</F5><p:F6>b3</p:F6><p:F7>c3</p:F7><p:F8>d3</p:F8></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <F5> is expected by Min Occurs value: Once. Element received: <F5>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P8_f6_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62896, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount><p:F5>a1</p:F5><F6 xmlns="urn:xp">b1</F6><p:F7>c1</p:F7><p:F8>d1</p:F8></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <F6> is expected by Min Occurs value: Once. Element received: <F6>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P8_f6_r3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62896, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount><p:F5>a1</p:F5><p:F6>b1</p:F6><p:F7>c1</p:F7><p:F8>d1</p:F8></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty><p:Amount>2.5</p:Amount><p:F5>a2</p:F5><p:F6>b2</p:F6><p:F7>c2</p:F7><p:F8>d2</p:F8></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty><p:Amount>3.5</p:Amount><p:F5>a3</p:F5><F6 xmlns="urn:xp">b3</F6><p:F7>c3</p:F7><p:F8>d3</p:F8></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <F6> is expected by Min Occurs value: Once. Element received: <F6>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P8_f7_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62896, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount><p:F5>a1</p:F5><p:F6>b1</p:F6><F7 xmlns="urn:xp">c1</F7><p:F8>d1</p:F8></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <F7> is expected by Min Occurs value: Once. Element received: <F7>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P8_f7_r3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62896, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount><p:F5>a1</p:F5><p:F6>b1</p:F6><p:F7>c1</p:F7><p:F8>d1</p:F8></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty><p:Amount>2.5</p:Amount><p:F5>a2</p:F5><p:F6>b2</p:F6><p:F7>c2</p:F7><p:F8>d2</p:F8></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty><p:Amount>3.5</p:Amount><p:F5>a3</p:F5><p:F6>b3</p:F6><F7 xmlns="urn:xp">c3</F7><p:F8>d3</p:F8></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <F7> is expected by Min Occurs value: Once. Element received: <F7>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P8_f8_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62896, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount><p:F5>a1</p:F5><p:F6>b1</p:F6><p:F7>c1</p:F7><F8 xmlns="urn:xp">d1</F8></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <F8> is expected by Min Occurs value: Once. Element received: <F8>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,');
        Observer.Verify();
    end;

    [Test]
    procedure C_P8_f8_r3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62896, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount><p:F5>a1</p:F5><p:F6>b1</p:F6><p:F7>c1</p:F7><p:F8>d1</p:F8></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty><p:Amount>2.5</p:Amount><p:F5>a2</p:F5><p:F6>b2</p:F6><p:F7>c2</p:F7><p:F8>d2</p:F8></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty><p:Amount>3.5</p:Amount><p:F5>a3</p:F5><p:F6>b3</p:F6><p:F7>c3</p:F7><F8 xmlns="urn:xp">d3</F8></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <F8> is expected by Min Occurs value: Once. Element received: <F8>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,');
        Observer.Verify();
    end;

    [Test]
    procedure C_L6_tp_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62898, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty><Amount>1.5</Amount><F5>a1</F5><F6>b1</F6></Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:1.5;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure C_L6_tp_r3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62898, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount><p:F5>a1</p:F5><p:F6>b1</p:F6></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty><p:Amount>2.5</p:Amount><p:F5>a2</p:F5><p:F6>b2</p:F6></p:Item><Item xmlns="urn:xp"><Code>R3</Code><Name>n3</Name><Qty>3</Qty><Amount>3.5</Amount><F5>a3</F5><F6>b3</F6></Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:1.5;R2=n2:2:2.5;R3=n3:3:3.5;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,');
        Observer.Verify();
    end;

    [Test]
    procedure C_L6_tpp_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62898, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount><p:F5>a1</p:F5><p:F6>b1</p:F6></Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:1.5;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure C_L6_tpp_r3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62898, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount><p:F5>a1</p:F5><p:F6>b1</p:F6></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty><p:Amount>2.5</p:Amount><p:F5>a2</p:F5><p:F6>b2</p:F6></p:Item><Item xmlns="urn:xp"><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty><p:Amount>3.5</p:Amount><p:F5>a3</p:F5><p:F6>b3</p:F6></Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:1.5;R2=n2:2:2.5;R3=n3:3:3.5;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,');
        Observer.Verify();
    end;

    [Test]
    procedure C_L6_f1_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62898, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><Code xmlns="urn:xp">R1</Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount><p:F5>a1</p:F5><p:F6>b1</p:F6></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:1.5;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure C_L6_f1_r3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62898, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount><p:F5>a1</p:F5><p:F6>b1</p:F6></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty><p:Amount>2.5</p:Amount><p:F5>a2</p:F5><p:F6>b2</p:F6></p:Item><p:Item><Code xmlns="urn:xp">R3</Code><p:Name>n3</p:Name><p:Qty>3</p:Qty><p:Amount>3.5</p:Amount><p:F5>a3</p:F5><p:F6>b3</p:F6></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:1.5;R2=n2:2:2.5;R3=n3:3:3.5;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,');
        Observer.Verify();
    end;

    [Test]
    procedure C_L6_f2_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62898, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xp">n1</Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount><p:F5>a1</p:F5><p:F6>b1</p:F6></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:1.5;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure C_L6_f2_r3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62898, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount><p:F5>a1</p:F5><p:F6>b1</p:F6></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty><p:Amount>2.5</p:Amount><p:F5>a2</p:F5><p:F6>b2</p:F6></p:Item><p:Item><p:Code>R3</p:Code><Name xmlns="urn:xp">n3</Name><p:Qty>3</p:Qty><p:Amount>3.5</p:Amount><p:F5>a3</p:F5><p:F6>b3</p:F6></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:1.5;R2=n2:2:2.5;R3=n3:3:3.5;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,');
        Observer.Verify();
    end;

    [Test]
    procedure C_L6_f3_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62898, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><Qty xmlns="urn:xp">1</Qty><p:Amount>1.5</p:Amount><p:F5>a1</p:F5><p:F6>b1</p:F6></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:1.5;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure C_L6_f3_r3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62898, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount><p:F5>a1</p:F5><p:F6>b1</p:F6></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty><p:Amount>2.5</p:Amount><p:F5>a2</p:F5><p:F6>b2</p:F6></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><Qty xmlns="urn:xp">3</Qty><p:Amount>3.5</p:Amount><p:F5>a3</p:F5><p:F6>b3</p:F6></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:1.5;R2=n2:2:2.5;R3=n3:3:3.5;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,');
        Observer.Verify();
    end;

    [Test]
    procedure C_L6_f4_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62898, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><Amount xmlns="urn:xp">1.5</Amount><p:F5>a1</p:F5><p:F6>b1</p:F6></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:1.5;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure C_L6_f4_r3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62898, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount><p:F5>a1</p:F5><p:F6>b1</p:F6></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty><p:Amount>2.5</p:Amount><p:F5>a2</p:F5><p:F6>b2</p:F6></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty><Amount xmlns="urn:xp">3.5</Amount><p:F5>a3</p:F5><p:F6>b3</p:F6></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:1.5;R2=n2:2:2.5;R3=n3:3:3.5;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,');
        Observer.Verify();
    end;

    [Test]
    procedure C_L6_f5_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62898, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount><F5 xmlns="urn:xp">a1</F5><p:F6>b1</p:F6></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:1.5;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure C_L6_f5_r3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62898, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount><p:F5>a1</p:F5><p:F6>b1</p:F6></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty><p:Amount>2.5</p:Amount><p:F5>a2</p:F5><p:F6>b2</p:F6></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty><p:Amount>3.5</p:Amount><F5 xmlns="urn:xp">a3</F5><p:F6>b3</p:F6></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:1.5;R2=n2:2:2.5;R3=n3:3:3.5;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,');
        Observer.Verify();
    end;

    [Test]
    procedure C_L6_f6_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62898, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount><p:F5>a1</p:F5><F6 xmlns="urn:xp">b1</F6></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:1.5;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure C_L6_f6_r3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62898, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty><p:Amount>1.5</p:Amount><p:F5>a1</p:F5><p:F6>b1</p:F6></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty><p:Amount>2.5</p:Amount><p:F5>a2</p:F5><p:F6>b2</p:F6></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty><p:Amount>3.5</p:Amount><p:F5>a3</p:F5><F6 xmlns="urn:xp">b3</F6></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:1.5;R2=n2:2:2.5;R3=n3:3:3.5;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,');
        Observer.Verify();
    end;

}

codeunit 62923 "LT XpM Axis D1"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure D_T3_ctl_brk0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62899, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;R3=n3:3:0;S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name n1,AfterAssign Qty,V.Qty 1,BeforeInsert R1,T.OnInsert R1,S.OnAfterInsert R1,AfterInsert R1,init 2,AfterAssign Code,AfterAssign Name,V.Name n2,AfterAssign Qty,V.Qty 2,BeforeInsert R2,T.OnInsert R2,S.OnAfterInsert R2,AfterInsert R2,init 3,AfterAssign Code,AfterAssign Name,V.Name n3,AfterAssign Qty,V.Qty 3,BeforeInsert R3,T.OnInsert R3,S.OnAfterInsert R3,AfterInsert R3,');
        Observer.Verify();
    end;

    [Test]
    procedure D_T3_tp_r1_brk0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62899, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure D_T3_tp_r2_brk0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62899, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name n1,AfterAssign Qty,V.Qty 1,BeforeInsert R1,T.OnInsert R1,S.OnAfterInsert R1,AfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure D_T3_tp_r3_brk0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62899, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R3</Code><Name>n3</Name><Qty>3</Qty></Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name n1,AfterAssign Qty,V.Qty 1,BeforeInsert R1,T.OnInsert R1,S.OnAfterInsert R1,AfterInsert R1,init 2,AfterAssign Code,AfterAssign Name,V.Name n2,AfterAssign Qty,V.Qty 2,BeforeInsert R2,T.OnInsert R2,S.OnAfterInsert R2,AfterInsert R2,');
        Observer.Verify();
    end;

    [Test]
    procedure D_T3_f2_r1_brk0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62899, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xp">n1</Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=init 1,AfterAssign Code,');
        Observer.Verify();
    end;

    [Test]
    procedure D_T3_f2_r2_brk0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62899, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><Name xmlns="urn:xp">n2</Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name n1,AfterAssign Qty,V.Qty 1,BeforeInsert R1,T.OnInsert R1,S.OnAfterInsert R1,AfterInsert R1,init 2,AfterAssign Code,');
        Observer.Verify();
    end;

    [Test]
    procedure D_T3_f2_r3_brk0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62899, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><Name xmlns="urn:xp">n3</Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name n1,AfterAssign Qty,V.Qty 1,BeforeInsert R1,T.OnInsert R1,S.OnAfterInsert R1,AfterInsert R1,init 2,AfterAssign Code,AfterAssign Name,V.Name n2,AfterAssign Qty,V.Qty 2,BeforeInsert R2,T.OnInsert R2,S.OnAfterInsert R2,AfterInsert R2,init 3,AfterAssign Code,');
        Observer.Verify();
    end;

    [Test]
    procedure D_T3_ctl_brk1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62899, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>', 1));
        Observer.Expect('import', 'ok ## rows=S0=s:0:0; ## trace=init 1,');
        Observer.Verify();
    end;

    [Test]
    procedure D_T3_tp_r1_brk1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62899, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>', 1));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure D_T3_tp_r2_brk1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62899, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>', 1));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=init 1,');
        Observer.Verify();
    end;

    [Test]
    procedure D_T3_tp_r3_brk1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62899, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R3</Code><Name>n3</Name><Qty>3</Qty></Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item></p:Items>', 1));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=init 1,');
        Observer.Verify();
    end;

    [Test]
    procedure D_T3_f2_r1_brk1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62899, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xp">n1</Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>', 1));
        Observer.Expect('import', 'ok ## rows=S0=s:0:0; ## trace=init 1,');
        Observer.Verify();
    end;

    [Test]
    procedure D_T3_f2_r2_brk1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62899, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><Name xmlns="urn:xp">n2</Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>', 1));
        Observer.Expect('import', 'ok ## rows=S0=s:0:0; ## trace=init 1,');
        Observer.Verify();
    end;

    [Test]
    procedure D_T3_f2_r3_brk1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62899, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><Name xmlns="urn:xp">n3</Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item></p:Items>', 1));
        Observer.Expect('import', 'ok ## rows=S0=s:0:0; ## trace=init 1,');
        Observer.Verify();
    end;

    [Test]
    procedure D_T3_ctl_brk2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62899, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>', 2));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name n1,AfterAssign Qty,V.Qty 1,BeforeInsert R1,T.OnInsert R1,S.OnAfterInsert R1,AfterInsert R1,init 2,');
        Observer.Verify();
    end;

    [Test]
    procedure D_T3_tp_r1_brk2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62899, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>', 2));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure D_T3_tp_r2_brk2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62899, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>', 2));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name n1,AfterAssign Qty,V.Qty 1,BeforeInsert R1,T.OnInsert R1,S.OnAfterInsert R1,AfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure D_T3_tp_r3_brk2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62899, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R3</Code><Name>n3</Name><Qty>3</Qty></Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item></p:Items>', 2));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name n1,AfterAssign Qty,V.Qty 1,BeforeInsert R1,T.OnInsert R1,S.OnAfterInsert R1,AfterInsert R1,init 2,');
        Observer.Verify();
    end;

    [Test]
    procedure D_T3_f2_r1_brk2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62899, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xp">n1</Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>', 2));
        Observer.Expect('import', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=init 1,AfterAssign Code,');
        Observer.Verify();
    end;

    [Test]
    procedure D_T3_f2_r2_brk2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62899, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><Name xmlns="urn:xp">n2</Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>', 2));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name n1,AfterAssign Qty,V.Qty 1,BeforeInsert R1,T.OnInsert R1,S.OnAfterInsert R1,AfterInsert R1,init 2,');
        Observer.Verify();
    end;

    [Test]
    procedure D_T3_f2_r3_brk2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62899, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><Name xmlns="urn:xp">n3</Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item></p:Items>', 2));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name n1,AfterAssign Qty,V.Qty 1,BeforeInsert R1,T.OnInsert R1,S.OnAfterInsert R1,AfterInsert R1,init 2,');
        Observer.Verify();
    end;

    [Test]
    procedure D_T3_ctl_brk3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62899, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>', 3));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name n1,AfterAssign Qty,V.Qty 1,BeforeInsert R1,T.OnInsert R1,S.OnAfterInsert R1,AfterInsert R1,init 2,AfterAssign Code,AfterAssign Name,V.Name n2,AfterAssign Qty,V.Qty 2,BeforeInsert R2,T.OnInsert R2,S.OnAfterInsert R2,AfterInsert R2,init 3,');
        Observer.Verify();
    end;

    [Test]
    procedure D_T3_tp_r1_brk3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62899, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>', 3));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure D_T3_tp_r2_brk3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62899, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>', 3));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name n1,AfterAssign Qty,V.Qty 1,BeforeInsert R1,T.OnInsert R1,S.OnAfterInsert R1,AfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure D_T3_tp_r3_brk3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62899, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R3</Code><Name>n3</Name><Qty>3</Qty></Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item></p:Items>', 3));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name n1,AfterAssign Qty,V.Qty 1,BeforeInsert R1,T.OnInsert R1,S.OnAfterInsert R1,AfterInsert R1,init 2,AfterAssign Code,AfterAssign Name,V.Name n2,AfterAssign Qty,V.Qty 2,BeforeInsert R2,T.OnInsert R2,S.OnAfterInsert R2,AfterInsert R2,');
        Observer.Verify();
    end;

    [Test]
    procedure D_T3_f2_r1_brk3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62899, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xp">n1</Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>', 3));
        Observer.Expect('import', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=init 1,AfterAssign Code,');
        Observer.Verify();
    end;

    [Test]
    procedure D_T3_f2_r2_brk3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62899, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><Name xmlns="urn:xp">n2</Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>', 3));
        Observer.Expect('import', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name n1,AfterAssign Qty,V.Qty 1,BeforeInsert R1,T.OnInsert R1,S.OnAfterInsert R1,AfterInsert R1,init 2,AfterAssign Code,');
        Observer.Verify();
    end;

    [Test]
    procedure D_T3_f2_r3_brk3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62899, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><Name xmlns="urn:xp">n3</Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item></p:Items>', 3));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name n1,AfterAssign Qty,V.Qty 1,BeforeInsert R1,T.OnInsert R1,S.OnAfterInsert R1,AfterInsert R1,init 2,AfterAssign Code,AfterAssign Name,V.Name n2,AfterAssign Qty,V.Qty 2,BeforeInsert R2,T.OnInsert R2,S.OnAfterInsert R2,AfterInsert R2,init 3,');
        Observer.Verify();
    end;

    [Test]
    procedure D_T3_ctl_bad1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62899, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>bad</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:bad name|Dialog ## rows=S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name bad,');
        Observer.Verify();
    end;

    [Test]
    procedure D_T3_tp_r1_bad1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62899, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><Code>R1</Code><Name>bad</Name><Qty>1</Qty></Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure D_T3_tp_r2_bad1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62899, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>bad</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:bad name|Dialog ## rows=S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name bad,');
        Observer.Verify();
    end;

    [Test]
    procedure D_T3_tp_r3_bad1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62899, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>bad</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R3</Code><Name>n3</Name><Qty>3</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:bad name|Dialog ## rows=S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name bad,');
        Observer.Verify();
    end;

    [Test]
    procedure D_T3_f3_r1_bad1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62899, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>bad</p:Name><Qty xmlns="urn:xp">1</Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:bad name|Dialog ## rows=S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name bad,');
        Observer.Verify();
    end;

    [Test]
    procedure D_T3_f3_r2_bad1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62899, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>bad</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><Qty xmlns="urn:xp">2</Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:bad name|Dialog ## rows=S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name bad,');
        Observer.Verify();
    end;

    [Test]
    procedure D_T3_f3_r3_bad1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62899, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>bad</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><Qty xmlns="urn:xp">3</Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:bad name|Dialog ## rows=S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name bad,');
        Observer.Verify();
    end;

    [Test]
    procedure D_T3_ctl_bad2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62899, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>bad</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:bad name|Dialog ## rows=S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name n1,AfterAssign Qty,V.Qty 1,BeforeInsert R1,T.OnInsert R1,S.OnAfterInsert R1,AfterInsert R1,init 2,AfterAssign Code,AfterAssign Name,V.Name bad,');
        Observer.Verify();
    end;

    [Test]
    procedure D_T3_tp_r1_bad2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62899, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item><p:Item><p:Code>R2</p:Code><p:Name>bad</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure D_T3_tp_r2_bad2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62899, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R2</Code><Name>bad</Name><Qty>2</Qty></Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name n1,AfterAssign Qty,V.Qty 1,BeforeInsert R1,T.OnInsert R1,S.OnAfterInsert R1,AfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure D_T3_tp_r3_bad2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62899, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>bad</p:Name><p:Qty>2</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R3</Code><Name>n3</Name><Qty>3</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:bad name|Dialog ## rows=S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name n1,AfterAssign Qty,V.Qty 1,BeforeInsert R1,T.OnInsert R1,S.OnAfterInsert R1,AfterInsert R1,init 2,AfterAssign Code,AfterAssign Name,V.Name bad,');
        Observer.Verify();
    end;

    [Test]
    procedure D_T3_f3_r1_bad2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62899, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><Qty xmlns="urn:xp">1</Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>bad</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <Qty>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name n1,');
        Observer.Verify();
    end;

    [Test]
    procedure D_T3_f3_r2_bad2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62899, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>bad</p:Name><Qty xmlns="urn:xp">2</Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:bad name|Dialog ## rows=S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name n1,AfterAssign Qty,V.Qty 1,BeforeInsert R1,T.OnInsert R1,S.OnAfterInsert R1,AfterInsert R1,init 2,AfterAssign Code,AfterAssign Name,V.Name bad,');
        Observer.Verify();
    end;

    [Test]
    procedure D_T3_f3_r3_bad2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62899, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>bad</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><Qty xmlns="urn:xp">3</Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:bad name|Dialog ## rows=S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name n1,AfterAssign Qty,V.Qty 1,BeforeInsert R1,T.OnInsert R1,S.OnAfterInsert R1,AfterInsert R1,init 2,AfterAssign Code,AfterAssign Name,V.Name bad,');
        Observer.Verify();
    end;

    [Test]
    procedure D_TL3_ctl_brk0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62900, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;R3=n3:3:0;S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name n1,AfterAssign Qty,V.Qty 1,BeforeInsert R1,T.OnInsert R1,S.OnAfterInsert R1,AfterInsert R1,init 2,AfterAssign Code,AfterAssign Name,V.Name n2,AfterAssign Qty,V.Qty 2,BeforeInsert R2,T.OnInsert R2,S.OnAfterInsert R2,AfterInsert R2,init 3,AfterAssign Code,AfterAssign Name,V.Name n3,AfterAssign Qty,V.Qty 3,BeforeInsert R3,T.OnInsert R3,S.OnAfterInsert R3,AfterInsert R3,');
        Observer.Verify();
    end;

    [Test]
    procedure D_TL3_tp_r1_brk0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62900, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name n1,AfterAssign Qty,V.Qty 1,BeforeInsert R1,T.OnInsert R1,S.OnAfterInsert R1,AfterInsert R1,init 2,AfterAssign Code,AfterAssign Name,V.Name n2,AfterAssign Qty,V.Qty 2,BeforeInsert R2,T.OnInsert R2,S.OnAfterInsert R2,AfterInsert R2,');
        Observer.Verify();
    end;

    [Test]
    procedure D_TL3_tp_r2_brk0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62900, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;R3=n3:3:0;S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name n1,AfterAssign Qty,V.Qty 1,BeforeInsert R1,T.OnInsert R1,S.OnAfterInsert R1,AfterInsert R1,init 2,AfterAssign Code,AfterAssign Name,V.Name n2,AfterAssign Qty,V.Qty 2,BeforeInsert R2,T.OnInsert R2,S.OnAfterInsert R2,AfterInsert R2,init 3,AfterAssign Code,AfterAssign Name,V.Name n3,AfterAssign Qty,V.Qty 3,BeforeInsert R3,T.OnInsert R3,S.OnAfterInsert R3,AfterInsert R3,');
        Observer.Verify();
    end;

    [Test]
    procedure D_TL3_tp_r3_brk0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62900, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R3</Code><Name>n3</Name><Qty>3</Qty></Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;R3=n3:3:0;R4=n4:4:0;S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name n1,AfterAssign Qty,V.Qty 1,BeforeInsert R1,T.OnInsert R1,S.OnAfterInsert R1,AfterInsert R1,init 2,AfterAssign Code,AfterAssign Name,V.Name n2,AfterAssign Qty,V.Qty 2,BeforeInsert R2,T.OnInsert R2,S.OnAfterInsert R2,AfterInsert R2,init 3,AfterAssign Code,AfterAssign Name,V.Name n3,AfterAssign Qty,V.Qty 3,BeforeInsert R3,T.OnInsert R3,S.OnAfterInsert R3,AfterInsert R3,init 4,AfterAssign Code,AfterAssign Name,V.Name n4,AfterAssign Qty,V.Qty 4,BeforeInsert R4,T.OnInsert R4,S.OnAfterInsert R4,AfterInsert R4,');
        Observer.Verify();
    end;

    [Test]
    procedure D_TL3_f2_r1_brk0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62900, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xp">n1</Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name n1,AfterAssign Qty,V.Qty 1,BeforeInsert R1,T.OnInsert R1,S.OnAfterInsert R1,AfterInsert R1,init 2,AfterAssign Code,AfterAssign Name,V.Name n2,AfterAssign Qty,V.Qty 2,BeforeInsert R2,T.OnInsert R2,S.OnAfterInsert R2,AfterInsert R2,');
        Observer.Verify();
    end;

    [Test]
    procedure D_TL3_f2_r2_brk0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62900, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><Name xmlns="urn:xp">n2</Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;R3=n3:3:0;S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name n1,AfterAssign Qty,V.Qty 1,BeforeInsert R1,T.OnInsert R1,S.OnAfterInsert R1,AfterInsert R1,init 2,AfterAssign Code,AfterAssign Name,V.Name n2,AfterAssign Qty,V.Qty 2,BeforeInsert R2,T.OnInsert R2,S.OnAfterInsert R2,AfterInsert R2,init 3,AfterAssign Code,AfterAssign Name,V.Name n3,AfterAssign Qty,V.Qty 3,BeforeInsert R3,T.OnInsert R3,S.OnAfterInsert R3,AfterInsert R3,');
        Observer.Verify();
    end;

    [Test]
    procedure D_TL3_f2_r3_brk0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62900, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><Name xmlns="urn:xp">n3</Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;R3=n3:3:0;R4=n4:4:0;S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name n1,AfterAssign Qty,V.Qty 1,BeforeInsert R1,T.OnInsert R1,S.OnAfterInsert R1,AfterInsert R1,init 2,AfterAssign Code,AfterAssign Name,V.Name n2,AfterAssign Qty,V.Qty 2,BeforeInsert R2,T.OnInsert R2,S.OnAfterInsert R2,AfterInsert R2,init 3,AfterAssign Code,AfterAssign Name,V.Name n3,AfterAssign Qty,V.Qty 3,BeforeInsert R3,T.OnInsert R3,S.OnAfterInsert R3,AfterInsert R3,init 4,AfterAssign Code,AfterAssign Name,V.Name n4,AfterAssign Qty,V.Qty 4,BeforeInsert R4,T.OnInsert R4,S.OnAfterInsert R4,AfterInsert R4,');
        Observer.Verify();
    end;

    [Test]
    procedure D_TL3_ctl_brk1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62900, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>', 1));
        Observer.Expect('import', 'ok ## rows=S0=s:0:0; ## trace=init 1,');
        Observer.Verify();
    end;

    [Test]
    procedure D_TL3_tp_r1_brk1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62900, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>', 1));
        Observer.Expect('import', 'ok ## rows=S0=s:0:0; ## trace=init 1,');
        Observer.Verify();
    end;

    [Test]
    procedure D_TL3_tp_r2_brk1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62900, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>', 1));
        Observer.Expect('import', 'ok ## rows=S0=s:0:0; ## trace=init 1,');
        Observer.Verify();
    end;

    [Test]
    procedure D_TL3_tp_r3_brk1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62900, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R3</Code><Name>n3</Name><Qty>3</Qty></Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item></p:Items>', 1));
        Observer.Expect('import', 'ok ## rows=S0=s:0:0; ## trace=init 1,');
        Observer.Verify();
    end;

    [Test]
    procedure D_TL3_f2_r1_brk1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62900, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xp">n1</Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>', 1));
        Observer.Expect('import', 'ok ## rows=S0=s:0:0; ## trace=init 1,');
        Observer.Verify();
    end;

    [Test]
    procedure D_TL3_f2_r2_brk1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62900, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><Name xmlns="urn:xp">n2</Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>', 1));
        Observer.Expect('import', 'ok ## rows=S0=s:0:0; ## trace=init 1,');
        Observer.Verify();
    end;

    [Test]
    procedure D_TL3_f2_r3_brk1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62900, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><Name xmlns="urn:xp">n3</Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item></p:Items>', 1));
        Observer.Expect('import', 'ok ## rows=S0=s:0:0; ## trace=init 1,');
        Observer.Verify();
    end;

    [Test]
    procedure D_TL3_ctl_brk2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62900, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>', 2));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name n1,AfterAssign Qty,V.Qty 1,BeforeInsert R1,T.OnInsert R1,S.OnAfterInsert R1,AfterInsert R1,init 2,');
        Observer.Verify();
    end;

    [Test]
    procedure D_TL3_tp_r1_brk2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62900, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>', 2));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name n1,AfterAssign Qty,V.Qty 1,BeforeInsert R1,T.OnInsert R1,S.OnAfterInsert R1,AfterInsert R1,init 2,');
        Observer.Verify();
    end;

    [Test]
    procedure D_TL3_tp_r2_brk2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62900, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>', 2));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name n1,AfterAssign Qty,V.Qty 1,BeforeInsert R1,T.OnInsert R1,S.OnAfterInsert R1,AfterInsert R1,init 2,');
        Observer.Verify();
    end;

    [Test]
    procedure D_TL3_tp_r3_brk2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62900, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R3</Code><Name>n3</Name><Qty>3</Qty></Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item></p:Items>', 2));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name n1,AfterAssign Qty,V.Qty 1,BeforeInsert R1,T.OnInsert R1,S.OnAfterInsert R1,AfterInsert R1,init 2,');
        Observer.Verify();
    end;

    [Test]
    procedure D_TL3_f2_r1_brk2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62900, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xp">n1</Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>', 2));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name n1,AfterAssign Qty,V.Qty 1,BeforeInsert R1,T.OnInsert R1,S.OnAfterInsert R1,AfterInsert R1,init 2,');
        Observer.Verify();
    end;

    [Test]
    procedure D_TL3_f2_r2_brk2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62900, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><Name xmlns="urn:xp">n2</Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>', 2));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name n1,AfterAssign Qty,V.Qty 1,BeforeInsert R1,T.OnInsert R1,S.OnAfterInsert R1,AfterInsert R1,init 2,');
        Observer.Verify();
    end;

    [Test]
    procedure D_TL3_f2_r3_brk2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62900, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><Name xmlns="urn:xp">n3</Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item></p:Items>', 2));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name n1,AfterAssign Qty,V.Qty 1,BeforeInsert R1,T.OnInsert R1,S.OnAfterInsert R1,AfterInsert R1,init 2,');
        Observer.Verify();
    end;

    [Test]
    procedure D_TL3_ctl_brk3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62900, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>', 3));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name n1,AfterAssign Qty,V.Qty 1,BeforeInsert R1,T.OnInsert R1,S.OnAfterInsert R1,AfterInsert R1,init 2,AfterAssign Code,AfterAssign Name,V.Name n2,AfterAssign Qty,V.Qty 2,BeforeInsert R2,T.OnInsert R2,S.OnAfterInsert R2,AfterInsert R2,init 3,');
        Observer.Verify();
    end;

    [Test]
    procedure D_TL3_tp_r1_brk3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62900, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>', 3));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name n1,AfterAssign Qty,V.Qty 1,BeforeInsert R1,T.OnInsert R1,S.OnAfterInsert R1,AfterInsert R1,init 2,AfterAssign Code,AfterAssign Name,V.Name n2,AfterAssign Qty,V.Qty 2,BeforeInsert R2,T.OnInsert R2,S.OnAfterInsert R2,AfterInsert R2,');
        Observer.Verify();
    end;

    [Test]
    procedure D_TL3_tp_r2_brk3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62900, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>', 3));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name n1,AfterAssign Qty,V.Qty 1,BeforeInsert R1,T.OnInsert R1,S.OnAfterInsert R1,AfterInsert R1,init 2,AfterAssign Code,AfterAssign Name,V.Name n2,AfterAssign Qty,V.Qty 2,BeforeInsert R2,T.OnInsert R2,S.OnAfterInsert R2,AfterInsert R2,init 3,');
        Observer.Verify();
    end;

    [Test]
    procedure D_TL3_tp_r3_brk3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62900, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R3</Code><Name>n3</Name><Qty>3</Qty></Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item></p:Items>', 3));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name n1,AfterAssign Qty,V.Qty 1,BeforeInsert R1,T.OnInsert R1,S.OnAfterInsert R1,AfterInsert R1,init 2,AfterAssign Code,AfterAssign Name,V.Name n2,AfterAssign Qty,V.Qty 2,BeforeInsert R2,T.OnInsert R2,S.OnAfterInsert R2,AfterInsert R2,init 3,');
        Observer.Verify();
    end;

    [Test]
    procedure D_TL3_f2_r1_brk3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62900, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xp">n1</Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>', 3));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name n1,AfterAssign Qty,V.Qty 1,BeforeInsert R1,T.OnInsert R1,S.OnAfterInsert R1,AfterInsert R1,init 2,AfterAssign Code,AfterAssign Name,V.Name n2,AfterAssign Qty,V.Qty 2,BeforeInsert R2,T.OnInsert R2,S.OnAfterInsert R2,AfterInsert R2,');
        Observer.Verify();
    end;

    [Test]
    procedure D_TL3_f2_r2_brk3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62900, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><Name xmlns="urn:xp">n2</Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>', 3));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name n1,AfterAssign Qty,V.Qty 1,BeforeInsert R1,T.OnInsert R1,S.OnAfterInsert R1,AfterInsert R1,init 2,AfterAssign Code,AfterAssign Name,V.Name n2,AfterAssign Qty,V.Qty 2,BeforeInsert R2,T.OnInsert R2,S.OnAfterInsert R2,AfterInsert R2,init 3,');
        Observer.Verify();
    end;

    [Test]
    procedure D_TL3_f2_r3_brk3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62900, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><Name xmlns="urn:xp">n3</Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item></p:Items>', 3));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name n1,AfterAssign Qty,V.Qty 1,BeforeInsert R1,T.OnInsert R1,S.OnAfterInsert R1,AfterInsert R1,init 2,AfterAssign Code,AfterAssign Name,V.Name n2,AfterAssign Qty,V.Qty 2,BeforeInsert R2,T.OnInsert R2,S.OnAfterInsert R2,AfterInsert R2,init 3,');
        Observer.Verify();
    end;

    [Test]
    procedure D_TL3_ctl_bad1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62900, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>bad</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:bad name|Dialog ## rows=S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name bad,');
        Observer.Verify();
    end;

    [Test]
    procedure D_TL3_tp_r1_bad1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62900, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><Code>R1</Code><Name>bad</Name><Qty>1</Qty></Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:bad name|Dialog ## rows=S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name bad,');
        Observer.Verify();
    end;

    [Test]
    procedure D_TL3_tp_r2_bad1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62900, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>bad</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:bad name|Dialog ## rows=S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name bad,');
        Observer.Verify();
    end;

    [Test]
    procedure D_TL3_tp_r3_bad1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62900, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>bad</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R3</Code><Name>n3</Name><Qty>3</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:bad name|Dialog ## rows=S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name bad,');
        Observer.Verify();
    end;

    [Test]
    procedure D_TL3_f3_r1_bad1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62900, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>bad</p:Name><Qty xmlns="urn:xp">1</Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:bad name|Dialog ## rows=S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name bad,');
        Observer.Verify();
    end;

    [Test]
    procedure D_TL3_f3_r2_bad1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62900, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>bad</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><Qty xmlns="urn:xp">2</Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:bad name|Dialog ## rows=S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name bad,');
        Observer.Verify();
    end;

    [Test]
    procedure D_TL3_f3_r3_bad1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62900, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>bad</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><Qty xmlns="urn:xp">3</Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:bad name|Dialog ## rows=S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name bad,');
        Observer.Verify();
    end;

    [Test]
    procedure D_TL3_ctl_bad2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62900, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>bad</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:bad name|Dialog ## rows=S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name n1,AfterAssign Qty,V.Qty 1,BeforeInsert R1,T.OnInsert R1,S.OnAfterInsert R1,AfterInsert R1,init 2,AfterAssign Code,AfterAssign Name,V.Name bad,');
        Observer.Verify();
    end;

    [Test]
    procedure D_TL3_tp_r1_bad2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62900, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item><p:Item><p:Code>R2</p:Code><p:Name>bad</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:bad name|Dialog ## rows=S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name n1,AfterAssign Qty,V.Qty 1,BeforeInsert R1,T.OnInsert R1,S.OnAfterInsert R1,AfterInsert R1,init 2,AfterAssign Code,AfterAssign Name,V.Name bad,');
        Observer.Verify();
    end;

    [Test]
    procedure D_TL3_tp_r2_bad2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62900, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R2</Code><Name>bad</Name><Qty>2</Qty></Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:bad name|Dialog ## rows=S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name n1,AfterAssign Qty,V.Qty 1,BeforeInsert R1,T.OnInsert R1,S.OnAfterInsert R1,AfterInsert R1,init 2,AfterAssign Code,AfterAssign Name,V.Name bad,');
        Observer.Verify();
    end;

    [Test]
    procedure D_TL3_tp_r3_bad2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62900, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>bad</p:Name><p:Qty>2</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R3</Code><Name>n3</Name><Qty>3</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:bad name|Dialog ## rows=S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name n1,AfterAssign Qty,V.Qty 1,BeforeInsert R1,T.OnInsert R1,S.OnAfterInsert R1,AfterInsert R1,init 2,AfterAssign Code,AfterAssign Name,V.Name bad,');
        Observer.Verify();
    end;

    [Test]
    procedure D_TL3_f3_r1_bad2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62900, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><Qty xmlns="urn:xp">1</Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>bad</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:bad name|Dialog ## rows=S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name n1,AfterAssign Qty,V.Qty 1,BeforeInsert R1,T.OnInsert R1,S.OnAfterInsert R1,AfterInsert R1,init 2,AfterAssign Code,AfterAssign Name,V.Name bad,');
        Observer.Verify();
    end;

    [Test]
    procedure D_TL3_f3_r2_bad2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62900, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>bad</p:Name><Qty xmlns="urn:xp">2</Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:bad name|Dialog ## rows=S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name n1,AfterAssign Qty,V.Qty 1,BeforeInsert R1,T.OnInsert R1,S.OnAfterInsert R1,AfterInsert R1,init 2,AfterAssign Code,AfterAssign Name,V.Name bad,');
        Observer.Verify();
    end;

    [Test]
    procedure D_TL3_f3_r3_bad2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62900, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>bad</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><Qty xmlns="urn:xp">3</Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:bad name|Dialog ## rows=S0=s:0:0; ## trace=init 1,AfterAssign Code,AfterAssign Name,V.Name n1,AfterAssign Qty,V.Qty 1,BeforeInsert R1,T.OnInsert R1,S.OnAfterInsert R1,AfterInsert R1,init 2,AfterAssign Code,AfterAssign Name,V.Name bad,');
        Observer.Verify();
    end;

}

codeunit 62924 "LT XpM Axis E1"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure E_Mppq_ctl_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62901, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><q:Qty>1</q:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mppq_tXp_plain_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62901, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mppq_tXq_plain_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62901, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xq"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:xq''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mppq_tXp_own_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62901, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><p:Code>R1</p:Code><p:Name>n1</p:Name><q:Qty>1</q:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mppq_tXq_own_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62901, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xq"><p:Code>R1</p:Code><p:Name>n1</p:Name><q:Qty>1</q:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:xq''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mppq_swapped_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62901, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><q:Code>R1</q:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Code'' in namespace ''urn:xq''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mppq_tXp_swapped_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62901, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><q:Code>R1</q:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mppq_f1Xp_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62901, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><Code xmlns="urn:xp">R1</Code><p:Name>n1</p:Name><q:Qty>1</q:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Code> is expected by Min Occurs value: Once. Element received: <Code>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mppq_f1Xq_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62901, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><Code xmlns="urn:xq">R1</Code><p:Name>n1</p:Name><q:Qty>1</q:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Code'' in namespace ''urn:xq''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mppq_f2Xp_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62901, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xp">n1</Name><q:Qty>1</q:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mppq_f2Xq_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62901, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xq">n1</Name><q:Qty>1</q:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Name'' in namespace ''urn:xq''. List of possible elements expected: ''Name'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mppq_f3Xp_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62901, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><Qty xmlns="urn:xp">1</Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Qty'' in namespace ''urn:xp''. List of possible elements expected: ''Qty'' in namespace ''urn:xq''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=V.Name n1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mppq_f3Xq_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62901, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><Qty xmlns="urn:xq">1</Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <Qty>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mppq_tXp_plain_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62901, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><q:Qty>1</q:Qty></p:Item><Item xmlns="urn:xp"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mppq_tXq_plain_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62901, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><q:Qty>1</q:Qty></p:Item><Item xmlns="urn:xq"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:xq''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mppq_tXp_own_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62901, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><q:Qty>1</q:Qty></p:Item><Item xmlns="urn:xp"><p:Code>R2</p:Code><p:Name>n2</p:Name><q:Qty>2</q:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mppq_tXq_own_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62901, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><q:Qty>1</q:Qty></p:Item><Item xmlns="urn:xq"><p:Code>R2</p:Code><p:Name>n2</p:Name><q:Qty>2</q:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:xq''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mppq_swapped_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62901, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><q:Qty>1</q:Qty></p:Item><p:Item><q:Code>R2</q:Code><q:Name>n2</q:Name><p:Qty>2</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Code'' in namespace ''urn:xq''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mppq_tXp_swapped_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62901, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><q:Qty>1</q:Qty></p:Item><Item xmlns="urn:xp"><q:Code>R2</q:Code><q:Name>n2</q:Name><p:Qty>2</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mpqp_ctl_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mpqp_tXp_plain_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mpqp_tXq_plain_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xq"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:xq''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mpqp_tXp_own_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><p:Code>R1</p:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mpqp_tXq_own_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xq"><p:Code>R1</p:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:xq''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mpqp_swapped_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><q:Code>R1</q:Code><p:Name>n1</p:Name><q:Qty>1</q:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Code'' in namespace ''urn:xq''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mpqp_tXp_swapped_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><q:Code>R1</q:Code><p:Name>n1</p:Name><q:Qty>1</q:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mpqp_f1Xp_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><Code xmlns="urn:xp">R1</Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Code> is expected by Min Occurs value: Once. Element received: <Code>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mpqp_f1Xq_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><Code xmlns="urn:xq">R1</Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Code'' in namespace ''urn:xq''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mpqp_f2Xp_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xp">n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Name'' in namespace ''urn:xp''. List of possible elements expected: ''Name'' in namespace ''urn:xq''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mpqp_f2Xq_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xq">n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mpqp_f3Xp_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><q:Name>n1</q:Name><Qty xmlns="urn:xp">1</Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <Qty>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mpqp_f3Xq_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><q:Name>n1</q:Name><Qty xmlns="urn:xq">1</Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Qty'' in namespace ''urn:xq''. List of possible elements expected: ''Qty'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=V.Name n1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mpqp_tXp_plain_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mpqp_tXq_plain_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xq"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:xq''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mpqp_tXp_own_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><p:Code>R2</p:Code><q:Name>n2</q:Name><p:Qty>2</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mpqp_tXq_own_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xq"><p:Code>R2</p:Code><q:Name>n2</q:Name><p:Qty>2</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:xq''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mpqp_swapped_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></p:Item><p:Item><q:Code>R2</q:Code><p:Name>n2</p:Name><q:Qty>2</q:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Code'' in namespace ''urn:xq''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mpqp_tXp_swapped_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><q:Code>R2</q:Code><p:Name>n2</p:Name><q:Qty>2</q:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mpqq_ctl_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62903, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><q:Name>n1</q:Name><q:Qty>1</q:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mpqq_tXp_plain_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62903, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mpqq_tXq_plain_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62903, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xq"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:xq''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mpqq_tXp_own_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62903, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><p:Code>R1</p:Code><q:Name>n1</q:Name><q:Qty>1</q:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mpqq_tXq_own_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62903, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xq"><p:Code>R1</p:Code><q:Name>n1</q:Name><q:Qty>1</q:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:xq''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mpqq_swapped_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62903, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><q:Code>R1</q:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Code'' in namespace ''urn:xq''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mpqq_tXp_swapped_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62903, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><q:Code>R1</q:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mpqq_f1Xp_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62903, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><Code xmlns="urn:xp">R1</Code><q:Name>n1</q:Name><q:Qty>1</q:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Code> is expected by Min Occurs value: Once. Element received: <Code>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mpqq_f1Xq_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62903, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><Code xmlns="urn:xq">R1</Code><q:Name>n1</q:Name><q:Qty>1</q:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Code'' in namespace ''urn:xq''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mpqq_f2Xp_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62903, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xp">n1</Name><q:Qty>1</q:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Name'' in namespace ''urn:xp''. List of possible elements expected: ''Name'' in namespace ''urn:xq''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mpqq_f2Xq_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62903, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xq">n1</Name><q:Qty>1</q:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mpqq_f3Xp_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62903, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><q:Name>n1</q:Name><Qty xmlns="urn:xp">1</Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Qty'' in namespace ''urn:xp''. List of possible elements expected: ''Qty'' in namespace ''urn:xq''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=V.Name n1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mpqq_f3Xq_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62903, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><q:Name>n1</q:Name><Qty xmlns="urn:xq">1</Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <Qty>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mpqq_tXp_plain_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62903, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><q:Name>n1</q:Name><q:Qty>1</q:Qty></p:Item><Item xmlns="urn:xp"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mpqq_tXq_plain_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62903, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><q:Name>n1</q:Name><q:Qty>1</q:Qty></p:Item><Item xmlns="urn:xq"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:xq''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mpqq_tXp_own_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62903, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><q:Name>n1</q:Name><q:Qty>1</q:Qty></p:Item><Item xmlns="urn:xp"><p:Code>R2</p:Code><q:Name>n2</q:Name><q:Qty>2</q:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mpqq_tXq_own_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62903, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><q:Name>n1</q:Name><q:Qty>1</q:Qty></p:Item><Item xmlns="urn:xq"><p:Code>R2</p:Code><q:Name>n2</q:Name><q:Qty>2</q:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:xq''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mpqq_swapped_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62903, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><q:Name>n1</q:Name><q:Qty>1</q:Qty></p:Item><p:Item><q:Code>R2</q:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Code'' in namespace ''urn:xq''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mpqq_tXp_swapped_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62903, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><q:Name>n1</q:Name><q:Qty>1</q:Qty></p:Item><Item xmlns="urn:xp"><q:Code>R2</q:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqpp_ctl_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62904, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><q:Code>R1</q:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqpp_tXp_plain_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62904, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqpp_tXq_plain_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62904, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xq"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:xq''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqpp_tXp_own_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62904, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><q:Code>R1</q:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqpp_tXq_own_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62904, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xq"><q:Code>R1</q:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:xq''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqpp_swapped_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62904, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><q:Name>n1</q:Name><q:Qty>1</q:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Code'' in namespace ''urn:xp''. List of possible elements expected: ''Code'' in namespace ''urn:xq''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqpp_tXp_swapped_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62904, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><p:Code>R1</p:Code><q:Name>n1</q:Name><q:Qty>1</q:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqpp_f1Xp_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62904, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><Code xmlns="urn:xp">R1</Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Code'' in namespace ''urn:xp''. List of possible elements expected: ''Code'' in namespace ''urn:xq''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqpp_f1Xq_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62904, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><Code xmlns="urn:xq">R1</Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Code> is expected by Min Occurs value: Once. Element received: <Code>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqpp_f2Xp_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62904, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><q:Code>R1</q:Code><Name xmlns="urn:xp">n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqpp_f2Xq_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62904, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><q:Code>R1</q:Code><Name xmlns="urn:xq">n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Name'' in namespace ''urn:xq''. List of possible elements expected: ''Name'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqpp_f3Xp_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62904, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><q:Code>R1</q:Code><p:Name>n1</p:Name><Qty xmlns="urn:xp">1</Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <Qty>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqpp_f3Xq_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62904, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><q:Code>R1</q:Code><p:Name>n1</p:Name><Qty xmlns="urn:xq">1</Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Qty'' in namespace ''urn:xq''. List of possible elements expected: ''Qty'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=V.Name n1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqpp_tXp_plain_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62904, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><q:Code>R1</q:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqpp_tXq_plain_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62904, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><q:Code>R1</q:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xq"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:xq''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqpp_tXp_own_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62904, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><q:Code>R1</q:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><q:Code>R2</q:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqpp_tXq_own_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62904, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><q:Code>R1</q:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xq"><q:Code>R2</q:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:xq''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqpp_swapped_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62904, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><q:Code>R1</q:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><q:Name>n2</q:Name><q:Qty>2</q:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Code'' in namespace ''urn:xp''. List of possible elements expected: ''Code'' in namespace ''urn:xq''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqpp_tXp_swapped_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62904, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><q:Code>R1</q:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><p:Code>R2</p:Code><q:Name>n2</q:Name><q:Qty>2</q:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqpq_ctl_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62905, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><q:Code>R1</q:Code><p:Name>n1</p:Name><q:Qty>1</q:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqpq_tXp_plain_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62905, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqpq_tXq_plain_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62905, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xq"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:xq''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqpq_tXp_own_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62905, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><q:Code>R1</q:Code><p:Name>n1</p:Name><q:Qty>1</q:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqpq_tXq_own_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62905, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xq"><q:Code>R1</q:Code><p:Name>n1</p:Name><q:Qty>1</q:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:xq''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqpq_swapped_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62905, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Code'' in namespace ''urn:xp''. List of possible elements expected: ''Code'' in namespace ''urn:xq''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqpq_tXp_swapped_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62905, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><p:Code>R1</p:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqpq_f1Xp_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62905, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><Code xmlns="urn:xp">R1</Code><p:Name>n1</p:Name><q:Qty>1</q:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Code'' in namespace ''urn:xp''. List of possible elements expected: ''Code'' in namespace ''urn:xq''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqpq_f1Xq_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62905, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><Code xmlns="urn:xq">R1</Code><p:Name>n1</p:Name><q:Qty>1</q:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Code> is expected by Min Occurs value: Once. Element received: <Code>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqpq_f2Xp_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62905, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><q:Code>R1</q:Code><Name xmlns="urn:xp">n1</Name><q:Qty>1</q:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqpq_f2Xq_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62905, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><q:Code>R1</q:Code><Name xmlns="urn:xq">n1</Name><q:Qty>1</q:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Name'' in namespace ''urn:xq''. List of possible elements expected: ''Name'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqpq_f3Xp_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62905, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><q:Code>R1</q:Code><p:Name>n1</p:Name><Qty xmlns="urn:xp">1</Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Qty'' in namespace ''urn:xp''. List of possible elements expected: ''Qty'' in namespace ''urn:xq''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=V.Name n1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqpq_f3Xq_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62905, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><q:Code>R1</q:Code><p:Name>n1</p:Name><Qty xmlns="urn:xq">1</Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <Qty>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqpq_tXp_plain_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62905, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><q:Code>R1</q:Code><p:Name>n1</p:Name><q:Qty>1</q:Qty></p:Item><Item xmlns="urn:xp"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqpq_tXq_plain_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62905, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><q:Code>R1</q:Code><p:Name>n1</p:Name><q:Qty>1</q:Qty></p:Item><Item xmlns="urn:xq"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:xq''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqpq_tXp_own_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62905, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><q:Code>R1</q:Code><p:Name>n1</p:Name><q:Qty>1</q:Qty></p:Item><Item xmlns="urn:xp"><q:Code>R2</q:Code><p:Name>n2</p:Name><q:Qty>2</q:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqpq_tXq_own_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62905, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><q:Code>R1</q:Code><p:Name>n1</p:Name><q:Qty>1</q:Qty></p:Item><Item xmlns="urn:xq"><q:Code>R2</q:Code><p:Name>n2</p:Name><q:Qty>2</q:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:xq''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqpq_swapped_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62905, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><q:Code>R1</q:Code><p:Name>n1</p:Name><q:Qty>1</q:Qty></p:Item><p:Item><p:Code>R2</p:Code><q:Name>n2</q:Name><p:Qty>2</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Code'' in namespace ''urn:xp''. List of possible elements expected: ''Code'' in namespace ''urn:xq''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqpq_tXp_swapped_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62905, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><q:Code>R1</q:Code><p:Name>n1</p:Name><q:Qty>1</q:Qty></p:Item><Item xmlns="urn:xp"><p:Code>R2</p:Code><q:Name>n2</q:Name><p:Qty>2</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqqp_ctl_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62906, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><q:Code>R1</q:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqqp_tXp_plain_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62906, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqqp_tXq_plain_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62906, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xq"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:xq''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqqp_tXp_own_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62906, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><q:Code>R1</q:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqqp_tXq_own_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62906, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xq"><q:Code>R1</q:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:xq''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqqp_swapped_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62906, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><q:Qty>1</q:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Code'' in namespace ''urn:xp''. List of possible elements expected: ''Code'' in namespace ''urn:xq''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqqp_tXp_swapped_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62906, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><p:Code>R1</p:Code><p:Name>n1</p:Name><q:Qty>1</q:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqqp_f1Xp_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62906, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><Code xmlns="urn:xp">R1</Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Code'' in namespace ''urn:xp''. List of possible elements expected: ''Code'' in namespace ''urn:xq''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqqp_f1Xq_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62906, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><Code xmlns="urn:xq">R1</Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Code> is expected by Min Occurs value: Once. Element received: <Code>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqqp_f2Xp_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62906, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><q:Code>R1</q:Code><Name xmlns="urn:xp">n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Name'' in namespace ''urn:xp''. List of possible elements expected: ''Name'' in namespace ''urn:xq''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqqp_f2Xq_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62906, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><q:Code>R1</q:Code><Name xmlns="urn:xq">n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqqp_f3Xp_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62906, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><q:Code>R1</q:Code><q:Name>n1</q:Name><Qty xmlns="urn:xp">1</Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <Qty>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqqp_f3Xq_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62906, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><q:Code>R1</q:Code><q:Name>n1</q:Name><Qty xmlns="urn:xq">1</Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Qty'' in namespace ''urn:xq''. List of possible elements expected: ''Qty'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=V.Name n1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqqp_tXp_plain_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62906, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><q:Code>R1</q:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqqp_tXq_plain_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62906, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><q:Code>R1</q:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xq"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:xq''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

}

codeunit 62925 "LT XpM Axis E2"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure E_Mqqp_tXp_own_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62906, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><q:Code>R1</q:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><q:Code>R2</q:Code><q:Name>n2</q:Name><p:Qty>2</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqqp_tXq_own_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62906, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><q:Code>R1</q:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xq"><q:Code>R2</q:Code><q:Name>n2</q:Name><p:Qty>2</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:xq''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqqp_swapped_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62906, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><q:Code>R1</q:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><q:Qty>2</q:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Code'' in namespace ''urn:xp''. List of possible elements expected: ''Code'' in namespace ''urn:xq''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqqp_tXp_swapped_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62906, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><q:Code>R1</q:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><p:Code>R2</p:Code><p:Name>n2</p:Name><q:Qty>2</q:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqqq_ctl_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62907, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><q:Code>R1</q:Code><q:Name>n1</q:Name><q:Qty>1</q:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqqq_tXp_plain_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62907, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqqq_tXq_plain_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62907, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xq"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:xq''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqqq_tXp_own_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62907, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><q:Code>R1</q:Code><q:Name>n1</q:Name><q:Qty>1</q:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqqq_tXq_own_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62907, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xq"><q:Code>R1</q:Code><q:Name>n1</q:Name><q:Qty>1</q:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:xq''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqqq_swapped_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62907, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Code'' in namespace ''urn:xp''. List of possible elements expected: ''Code'' in namespace ''urn:xq''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqqq_tXp_swapped_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62907, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqqq_f1Xp_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62907, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><Code xmlns="urn:xp">R1</Code><q:Name>n1</q:Name><q:Qty>1</q:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Code'' in namespace ''urn:xp''. List of possible elements expected: ''Code'' in namespace ''urn:xq''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqqq_f1Xq_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62907, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><Code xmlns="urn:xq">R1</Code><q:Name>n1</q:Name><q:Qty>1</q:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Code> is expected by Min Occurs value: Once. Element received: <Code>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqqq_f2Xp_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62907, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><q:Code>R1</q:Code><Name xmlns="urn:xp">n1</Name><q:Qty>1</q:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Name'' in namespace ''urn:xp''. List of possible elements expected: ''Name'' in namespace ''urn:xq''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqqq_f2Xq_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62907, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><q:Code>R1</q:Code><Name xmlns="urn:xq">n1</Name><q:Qty>1</q:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqqq_f3Xp_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62907, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><q:Code>R1</q:Code><q:Name>n1</q:Name><Qty xmlns="urn:xp">1</Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Qty'' in namespace ''urn:xp''. List of possible elements expected: ''Qty'' in namespace ''urn:xq''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=V.Name n1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqqq_f3Xq_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62907, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><q:Code>R1</q:Code><q:Name>n1</q:Name><Qty xmlns="urn:xq">1</Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <Qty>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqqq_tXp_plain_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62907, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><q:Code>R1</q:Code><q:Name>n1</q:Name><q:Qty>1</q:Qty></p:Item><Item xmlns="urn:xp"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqqq_tXq_plain_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62907, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><q:Code>R1</q:Code><q:Name>n1</q:Name><q:Qty>1</q:Qty></p:Item><Item xmlns="urn:xq"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:xq''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqqq_tXp_own_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62907, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><q:Code>R1</q:Code><q:Name>n1</q:Name><q:Qty>1</q:Qty></p:Item><Item xmlns="urn:xp"><q:Code>R2</q:Code><q:Name>n2</q:Name><q:Qty>2</q:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqqq_tXq_own_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62907, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><q:Code>R1</q:Code><q:Name>n1</q:Name><q:Qty>1</q:Qty></p:Item><Item xmlns="urn:xq"><q:Code>R2</q:Code><q:Name>n2</q:Name><q:Qty>2</q:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:xq''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqqq_swapped_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62907, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><q:Code>R1</q:Code><q:Name>n1</q:Name><q:Qty>1</q:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Code'' in namespace ''urn:xp''. List of possible elements expected: ''Code'' in namespace ''urn:xq''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_Mqqq_tXp_swapped_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62907, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><q:Code>R1</q:Code><q:Name>n1</q:Name><q:Qty>1</q:Qty></p:Item><Item xmlns="urn:xp"><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure E_NQ_pqp_ctl_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62908, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><q:Item><p:Code>R1</p:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></q:Item></p:Items>'));
        Observer.Expect('import', 'error:The ''urn:xp:Code'' element is not declared.|XmlPortImport:XmlSchema ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_NQ_pqp_tXp_plain_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62908, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The ''urn:xp:Code'' element is not declared.|XmlPortImport:XmlSchema ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_NQ_pqp_tXq_plain_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62908, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xq"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The ''urn:xp:Code'' element is not declared.|XmlPortImport:XmlSchema ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_NQ_pqp_tXp_own_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62908, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><p:Code>R1</p:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The ''urn:xp:Code'' element is not declared.|XmlPortImport:XmlSchema ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_NQ_pqp_tXq_own_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62908, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xq"><p:Code>R1</p:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The ''urn:xp:Code'' element is not declared.|XmlPortImport:XmlSchema ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_NQ_pqp_swapped_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62908, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><q:Item><q:Code>R1</q:Code><p:Name>n1</p:Name><q:Qty>1</q:Qty></q:Item></p:Items>'));
        Observer.Expect('import', 'error:The ''urn:xp:Code'' element is not declared.|XmlPortImport:XmlSchema ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_NQ_pqp_tXp_swapped_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62908, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><q:Code>R1</q:Code><p:Name>n1</p:Name><q:Qty>1</q:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The ''urn:xp:Code'' element is not declared.|XmlPortImport:XmlSchema ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_NQ_pqp_f1Xp_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62908, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><q:Item><Code xmlns="urn:xp">R1</Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></q:Item></p:Items>'));
        Observer.Expect('import', 'error:The ''urn:xp:Code'' element is not declared.|XmlPortImport:XmlSchema ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_NQ_pqp_f1Xq_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62908, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><q:Item><Code xmlns="urn:xq">R1</Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></q:Item></p:Items>'));
        Observer.Expect('import', 'error:The ''urn:xp:Code'' element is not declared.|XmlPortImport:XmlSchema ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_NQ_pqp_f2Xp_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62908, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><q:Item><p:Code>R1</p:Code><Name xmlns="urn:xp">n1</Name><p:Qty>1</p:Qty></q:Item></p:Items>'));
        Observer.Expect('import', 'error:The ''urn:xp:Code'' element is not declared.|XmlPortImport:XmlSchema ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_NQ_pqp_f2Xq_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62908, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><q:Item><p:Code>R1</p:Code><Name xmlns="urn:xq">n1</Name><p:Qty>1</p:Qty></q:Item></p:Items>'));
        Observer.Expect('import', 'error:The ''urn:xp:Code'' element is not declared.|XmlPortImport:XmlSchema ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_NQ_pqp_f3Xp_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62908, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><q:Item><p:Code>R1</p:Code><q:Name>n1</q:Name><Qty xmlns="urn:xp">1</Qty></q:Item></p:Items>'));
        Observer.Expect('import', 'error:The ''urn:xp:Code'' element is not declared.|XmlPortImport:XmlSchema ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_NQ_pqp_f3Xq_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62908, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><q:Item><p:Code>R1</p:Code><q:Name>n1</q:Name><Qty xmlns="urn:xq">1</Qty></q:Item></p:Items>'));
        Observer.Expect('import', 'error:The ''urn:xp:Code'' element is not declared.|XmlPortImport:XmlSchema ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_NQ_ppp_ctl_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62909, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><q:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></q:Item></p:Items>'));
        Observer.Expect('import', 'error:The ''urn:xp:Code'' element is not declared.|XmlPortImport:XmlSchema ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_NQ_ppp_tXp_plain_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62909, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The ''urn:xp:Code'' element is not declared.|XmlPortImport:XmlSchema ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_NQ_ppp_tXq_plain_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62909, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xq"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The ''urn:xp:Code'' element is not declared.|XmlPortImport:XmlSchema ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_NQ_ppp_tXp_own_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62909, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The ''urn:xp:Code'' element is not declared.|XmlPortImport:XmlSchema ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_NQ_ppp_tXq_own_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62909, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xq"><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The ''urn:xp:Code'' element is not declared.|XmlPortImport:XmlSchema ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_NQ_ppp_swapped_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62909, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><q:Item><q:Code>R1</q:Code><q:Name>n1</q:Name><q:Qty>1</q:Qty></q:Item></p:Items>'));
        Observer.Expect('import', 'error:The ''urn:xp:Code'' element is not declared.|XmlPortImport:XmlSchema ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_NQ_ppp_tXp_swapped_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62909, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><q:Code>R1</q:Code><q:Name>n1</q:Name><q:Qty>1</q:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The ''urn:xp:Code'' element is not declared.|XmlPortImport:XmlSchema ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_NQ_ppp_f1Xp_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62909, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><q:Item><Code xmlns="urn:xp">R1</Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></q:Item></p:Items>'));
        Observer.Expect('import', 'error:The ''urn:xp:Code'' element is not declared.|XmlPortImport:XmlSchema ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_NQ_ppp_f1Xq_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62909, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><q:Item><Code xmlns="urn:xq">R1</Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></q:Item></p:Items>'));
        Observer.Expect('import', 'error:The ''urn:xp:Code'' element is not declared.|XmlPortImport:XmlSchema ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_NQ_ppp_f2Xp_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62909, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><q:Item><p:Code>R1</p:Code><Name xmlns="urn:xp">n1</Name><p:Qty>1</p:Qty></q:Item></p:Items>'));
        Observer.Expect('import', 'error:The ''urn:xp:Code'' element is not declared.|XmlPortImport:XmlSchema ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_NQ_ppp_f2Xq_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62909, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><q:Item><p:Code>R1</p:Code><Name xmlns="urn:xq">n1</Name><p:Qty>1</p:Qty></q:Item></p:Items>'));
        Observer.Expect('import', 'error:The ''urn:xp:Code'' element is not declared.|XmlPortImport:XmlSchema ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_NQ_ppp_f3Xp_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62909, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><q:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><Qty xmlns="urn:xp">1</Qty></q:Item></p:Items>'));
        Observer.Expect('import', 'error:The ''urn:xp:Code'' element is not declared.|XmlPortImport:XmlSchema ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure E_NQ_ppp_f3Xq_r1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62909, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><q:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><Qty xmlns="urn:xq">1</Qty></q:Item></p:Items>'));
        Observer.Expect('import', 'error:The ''urn:xp:Code'' element is not declared.|XmlPortImport:XmlSchema ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

}

codeunit 62926 "LT XpM Axis F1"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure F_P3_tp_altq_xp_f1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><q:Code xmlns:q="urn:xp">R1</q:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Code> is expected by Min Occurs value: Once. Element received: <q:Code>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_P3_tp_q_foreign_f1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><q:Code xmlns:q="urn:z">R1</q:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Code'' in namespace ''urn:z''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_P3_tp_p_foreign_f1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code xmlns:p="urn:z">R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Code'' in namespace ''urn:z''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_P3_tp_p_to_xq_f1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code xmlns:p="urn:xq">R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Code'' in namespace ''urn:xq''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_P3_tp_r_xp_f1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><r:Code xmlns:r="urn:xp">R1</r:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Code> is expected by Min Occurs value: Once. Element received: <r:Code>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_P3_tp_altq_xp_f2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><q:Name xmlns:q="urn:xp">n1</q:Name><p:Qty>1</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <q:Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_P3_tp_q_foreign_f2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><q:Name xmlns:q="urn:z">n1</q:Name><p:Qty>1</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Name'' in namespace ''urn:z''. List of possible elements expected: ''Name'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_P3_tp_p_foreign_f2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name xmlns:p="urn:z">n1</p:Name><p:Qty>1</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Name'' in namespace ''urn:z''. List of possible elements expected: ''Name'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_P3_tp_p_to_xq_f2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name xmlns:p="urn:xq">n1</p:Name><p:Qty>1</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Name'' in namespace ''urn:xq''. List of possible elements expected: ''Name'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_P3_tp_r_xp_f2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><r:Name xmlns:r="urn:xp">n1</r:Name><p:Qty>1</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <r:Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_P3_tp_altq_xp_f3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><q:Qty xmlns:q="urn:xp">1</q:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <q:Qty>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,');
        Observer.Verify();
    end;

    [Test]
    procedure F_P3_tp_q_foreign_f3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><q:Qty xmlns:q="urn:z">1</q:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Qty'' in namespace ''urn:z''. List of possible elements expected: ''Qty'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=V.Name n1,');
        Observer.Verify();
    end;

    [Test]
    procedure F_P3_tp_p_foreign_f3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty xmlns:p="urn:z">1</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Qty'' in namespace ''urn:z''. List of possible elements expected: ''Qty'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=V.Name n1,');
        Observer.Verify();
    end;

    [Test]
    procedure F_P3_tp_p_to_xq_f3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty xmlns:p="urn:xq">1</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Qty'' in namespace ''urn:xq''. List of possible elements expected: ''Qty'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=V.Name n1,');
        Observer.Verify();
    end;

    [Test]
    procedure F_P3_tp_r_xp_f3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><r:Qty xmlns:r="urn:xp">1</r:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <r:Qty>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,');
        Observer.Verify();
    end;

    [Test]
    procedure F_P3_tdx_altq_xp_f1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><q:Code xmlns:q="urn:xp">R1</q:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_P3_tdx_q_foreign_f1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><q:Code xmlns:q="urn:z">R1</q:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_P3_tdx_p_foreign_f1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><p:Code xmlns:p="urn:z">R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_P3_tdx_p_to_xq_f1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><p:Code xmlns:p="urn:xq">R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_P3_tdx_r_xp_f1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><r:Code xmlns:r="urn:xp">R1</r:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_P3_tdx_altq_xp_f2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><p:Code>R1</p:Code><q:Name xmlns:q="urn:xp">n1</q:Name><p:Qty>1</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_P3_tdx_q_foreign_f2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><p:Code>R1</p:Code><q:Name xmlns:q="urn:z">n1</q:Name><p:Qty>1</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_P3_tdx_p_foreign_f2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><p:Code>R1</p:Code><p:Name xmlns:p="urn:z">n1</p:Name><p:Qty>1</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_P3_tdx_p_to_xq_f2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><p:Code>R1</p:Code><p:Name xmlns:p="urn:xq">n1</p:Name><p:Qty>1</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_P3_tdx_r_xp_f2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><p:Code>R1</p:Code><r:Name xmlns:r="urn:xp">n1</r:Name><p:Qty>1</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_P3_tdx_altq_xp_f3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><p:Code>R1</p:Code><p:Name>n1</p:Name><q:Qty xmlns:q="urn:xp">1</q:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_P3_tdx_q_foreign_f3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><p:Code>R1</p:Code><p:Name>n1</p:Name><q:Qty xmlns:q="urn:z">1</q:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_P3_tdx_p_foreign_f3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty xmlns:p="urn:z">1</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_P3_tdx_p_to_xq_f3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty xmlns:p="urn:xq">1</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_P3_tdx_r_xp_f3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><p:Code>R1</p:Code><p:Name>n1</p:Name><r:Qty xmlns:r="urn:xp">1</r:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_P3_item_p_foreign_pkids()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item xmlns:p="urn:z"><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:z''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_P3_item_p_foreign_plainkids()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item xmlns:p="urn:z"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:z''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_P3_item_q_xp_pkids()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><q:Item xmlns:q="urn:xp"><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></q:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <q:Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_P3_item_q_xp_plainkids()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><q:Item xmlns:q="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></q:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <q:Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_P3_item_p_xq_pkids()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item xmlns:p="urn:xq"><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:xq''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_P3_item_p_xq_plainkids()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item xmlns:p="urn:xq"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:xq''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_P3_rootq_xp_qkids()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xp"><q:Item><q:Code>R1</q:Code><q:Name>n1</q:Name><q:Qty>1</q:Qty></q:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <q:Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_P3_rootq_xp_tdx()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xp"><Item xmlns="urn:xp"><q:Code>R1</q:Code><q:Name>n1</q:Name><q:Qty>1</q:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_Mpqp_tp_altq_xp_f1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><q:Code xmlns:q="urn:xp">R1</q:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Code> is expected by Min Occurs value: Once. Element received: <q:Code>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_Mpqp_tp_q_foreign_f1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><q:Code xmlns:q="urn:z">R1</q:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Code'' in namespace ''urn:z''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_Mpqp_tp_p_foreign_f1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code xmlns:p="urn:z">R1</p:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Code'' in namespace ''urn:z''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_Mpqp_tp_p_to_xq_f1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code xmlns:p="urn:xq">R1</p:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Code'' in namespace ''urn:xq''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_Mpqp_tp_r_xp_f1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><r:Code xmlns:r="urn:xp">R1</r:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Code> is expected by Min Occurs value: Once. Element received: <r:Code>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_Mpqp_tp_altq_xp_f2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><q:Name xmlns:q="urn:xp">n1</q:Name><p:Qty>1</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Name'' in namespace ''urn:xp''. List of possible elements expected: ''Name'' in namespace ''urn:xq''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_Mpqp_tp_q_foreign_f2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><q:Name xmlns:q="urn:z">n1</q:Name><p:Qty>1</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Name'' in namespace ''urn:z''. List of possible elements expected: ''Name'' in namespace ''urn:xq''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_Mpqp_tp_p_foreign_f2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name xmlns:p="urn:z">n1</p:Name><p:Qty>1</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Name'' in namespace ''urn:z''. List of possible elements expected: ''Name'' in namespace ''urn:xq''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_Mpqp_tp_p_to_xq_f2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name xmlns:p="urn:xq">n1</p:Name><p:Qty>1</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <p:Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_Mpqp_tp_r_xp_f2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><r:Name xmlns:r="urn:xp">n1</r:Name><p:Qty>1</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Name'' in namespace ''urn:xp''. List of possible elements expected: ''Name'' in namespace ''urn:xq''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_Mpqp_tp_altq_xp_f3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><q:Name>n1</q:Name><q:Qty xmlns:q="urn:xp">1</q:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <q:Qty>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,');
        Observer.Verify();
    end;

    [Test]
    procedure F_Mpqp_tp_q_foreign_f3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><q:Name>n1</q:Name><q:Qty xmlns:q="urn:z">1</q:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Qty'' in namespace ''urn:z''. List of possible elements expected: ''Qty'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=V.Name n1,');
        Observer.Verify();
    end;

    [Test]
    procedure F_Mpqp_tp_p_foreign_f3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><q:Name>n1</q:Name><p:Qty xmlns:p="urn:z">1</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Qty'' in namespace ''urn:z''. List of possible elements expected: ''Qty'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=V.Name n1,');
        Observer.Verify();
    end;

    [Test]
    procedure F_Mpqp_tp_p_to_xq_f3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><q:Name>n1</q:Name><p:Qty xmlns:p="urn:xq">1</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Qty'' in namespace ''urn:xq''. List of possible elements expected: ''Qty'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=V.Name n1,');
        Observer.Verify();
    end;

    [Test]
    procedure F_Mpqp_tp_r_xp_f3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><q:Name>n1</q:Name><r:Qty xmlns:r="urn:xp">1</r:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Qty> is expected by Min Occurs value: Once. Element received: <r:Qty>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=V.Name n1,');
        Observer.Verify();
    end;

    [Test]
    procedure F_Mpqp_tdx_altq_xp_f1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><q:Code xmlns:q="urn:xp">R1</q:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_Mpqp_tdx_q_foreign_f1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><q:Code xmlns:q="urn:z">R1</q:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_Mpqp_tdx_p_foreign_f1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><p:Code xmlns:p="urn:z">R1</p:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_Mpqp_tdx_p_to_xq_f1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><p:Code xmlns:p="urn:xq">R1</p:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_Mpqp_tdx_r_xp_f1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><r:Code xmlns:r="urn:xp">R1</r:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_Mpqp_tdx_altq_xp_f2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><p:Code>R1</p:Code><q:Name xmlns:q="urn:xp">n1</q:Name><p:Qty>1</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_Mpqp_tdx_q_foreign_f2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><p:Code>R1</p:Code><q:Name xmlns:q="urn:z">n1</q:Name><p:Qty>1</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_Mpqp_tdx_p_foreign_f2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><p:Code>R1</p:Code><p:Name xmlns:p="urn:z">n1</p:Name><p:Qty>1</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_Mpqp_tdx_p_to_xq_f2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><p:Code>R1</p:Code><p:Name xmlns:p="urn:xq">n1</p:Name><p:Qty>1</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_Mpqp_tdx_r_xp_f2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><p:Code>R1</p:Code><r:Name xmlns:r="urn:xp">n1</r:Name><p:Qty>1</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_Mpqp_tdx_altq_xp_f3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><p:Code>R1</p:Code><q:Name>n1</q:Name><q:Qty xmlns:q="urn:xp">1</q:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_Mpqp_tdx_q_foreign_f3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><p:Code>R1</p:Code><q:Name>n1</q:Name><q:Qty xmlns:q="urn:z">1</q:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_Mpqp_tdx_p_foreign_f3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><p:Code>R1</p:Code><q:Name>n1</q:Name><p:Qty xmlns:p="urn:z">1</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_Mpqp_tdx_p_to_xq_f3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><p:Code>R1</p:Code><q:Name>n1</q:Name><p:Qty xmlns:p="urn:xq">1</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_Mpqp_tdx_r_xp_f3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><p:Code>R1</p:Code><q:Name>n1</q:Name><r:Qty xmlns:r="urn:xp">1</r:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_Mpqp_item_p_foreign_pkids()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item xmlns:p="urn:z"><p:Code>R1</p:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:z''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_Mpqp_item_p_foreign_plainkids()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item xmlns:p="urn:z"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:z''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_Mpqp_item_q_xp_pkids()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><q:Item xmlns:q="urn:xp"><p:Code>R1</p:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></q:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <q:Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_Mpqp_item_q_xp_plainkids()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><q:Item xmlns:q="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></q:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <q:Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_Mpqp_item_p_xq_pkids()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item xmlns:p="urn:xq"><p:Code>R1</p:Code><q:Name>n1</q:Name><p:Qty>1</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:xq''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_Mpqp_item_p_xq_plainkids()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item xmlns:p="urn:xq"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:xq''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_Mpqp_rootq_xp_qkids()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xp"><q:Item><q:Code>R1</q:Code><q:Name>n1</q:Name><q:Qty>1</q:Qty></q:Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <q:Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure F_Mpqp_rootq_xp_tdx()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62902, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xp"><Item xmlns="urn:xp"><q:Code>R1</q:Code><q:Name>n1</q:Name><q:Qty>1</q:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

}

codeunit 62927 "LT XpM Axis G1"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure G_P3_R0_C0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure G_P3_R0_C1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp"><Item><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_P3_R0_C2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_P3_R0_C3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:xp"><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_P3_R0_C4()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Items xmlns:p="urn:xp"><p:Item><Code>R1</Code><Name>n1</Name><Qty>1</Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Code''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_P3_R1_C0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Other xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></p:Other>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The ''urn:xp:Other'' element is not declared.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_P3_R1_C1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Other xmlns:p="urn:xp"><Item><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Other>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The ''urn:xp:Other'' element is not declared.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_P3_R1_C2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Other xmlns:p="urn:xp"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Other>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The ''urn:xp:Other'' element is not declared.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_P3_R1_C3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Other xmlns:p="urn:xp"><Item xmlns="urn:xp"><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></Item></p:Other>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The ''urn:xp:Other'' element is not declared.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_P3_R1_C4()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<p:Other xmlns:p="urn:xp"><p:Item><Code>R1</Code><Name>n1</Name><Qty>1</Qty></p:Item></p:Other>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The ''urn:xp:Other'' element is not declared.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_P3_R2_C0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<Items xmlns="urn:xp" xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></Items>'));
        Observer.Expect('import', 'error:The element <Items> cannot be found in the object description.|XmlPortElementNotFound ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_P3_R2_C1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<Items xmlns="urn:xp" xmlns:p="urn:xp"><Item><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></Items>'));
        Observer.Expect('import', 'error:The element <Items> cannot be found in the object description.|XmlPortElementNotFound ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_P3_R2_C2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<Items xmlns="urn:xp" xmlns:p="urn:xp"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></Items>'));
        Observer.Expect('import', 'error:The element <Items> cannot be found in the object description.|XmlPortElementNotFound ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_P3_R2_C3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<Items xmlns="urn:xp" xmlns:p="urn:xp"><Item xmlns="urn:xp"><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></Item></Items>'));
        Observer.Expect('import', 'error:The element <Items> cannot be found in the object description.|XmlPortElementNotFound ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_P3_R2_C4()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<Items xmlns="urn:xp" xmlns:p="urn:xp"><p:Item><Code>R1</Code><Name>n1</Name><Qty>1</Qty></p:Item></Items>'));
        Observer.Expect('import', 'error:The element <Items> cannot be found in the object description.|XmlPortElementNotFound ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_P3_R3_C0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<Other xmlns="urn:xp" xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></Other>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The ''urn:xp:Other'' element is not declared.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_P3_R3_C1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<Other xmlns="urn:xp" xmlns:p="urn:xp"><Item><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></Other>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The ''urn:xp:Other'' element is not declared.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_P3_R3_C2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<Other xmlns="urn:xp" xmlns:p="urn:xp"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></Other>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The ''urn:xp:Other'' element is not declared.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_P3_R3_C3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<Other xmlns="urn:xp" xmlns:p="urn:xp"><Item xmlns="urn:xp"><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></Item></Other>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The ''urn:xp:Other'' element is not declared.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_P3_R3_C4()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<Other xmlns="urn:xp" xmlns:p="urn:xp"><p:Item><Code>R1</Code><Name>n1</Name><Qty>1</Qty></p:Item></Other>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The ''urn:xp:Other'' element is not declared.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_P3_R4_C0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<Items xmlns="urn:z" xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></Items>'));
        Observer.Expect('import', 'error:The element <Items> cannot be found in the object description.|XmlPortElementNotFound ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_P3_R4_C1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<Items xmlns="urn:z" xmlns:p="urn:xp"><Item><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></Items>'));
        Observer.Expect('import', 'error:The element <Items> cannot be found in the object description.|XmlPortElementNotFound ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_P3_R4_C2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<Items xmlns="urn:z" xmlns:p="urn:xp"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></Items>'));
        Observer.Expect('import', 'error:The element <Items> cannot be found in the object description.|XmlPortElementNotFound ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_P3_R4_C3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<Items xmlns="urn:z" xmlns:p="urn:xp"><Item xmlns="urn:xp"><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></Item></Items>'));
        Observer.Expect('import', 'error:The element <Items> cannot be found in the object description.|XmlPortElementNotFound ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_P3_R4_C4()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<Items xmlns="urn:z" xmlns:p="urn:xp"><p:Item><Code>R1</Code><Name>n1</Name><Qty>1</Qty></p:Item></Items>'));
        Observer.Expect('import', 'error:The element <Items> cannot be found in the object description.|XmlPortElementNotFound ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_P3_R5_C0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<Other xmlns="urn:z" xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></Other>'));
        Observer.Expect('import', 'error:The element <Items> cannot be found in the object description.|XmlPortElementNotFound ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_P3_R5_C1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<Other xmlns="urn:z" xmlns:p="urn:xp"><Item><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></Other>'));
        Observer.Expect('import', 'error:The element <Items> cannot be found in the object description.|XmlPortElementNotFound ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_P3_R5_C2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<Other xmlns="urn:z" xmlns:p="urn:xp"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></Other>'));
        Observer.Expect('import', 'error:The element <Items> cannot be found in the object description.|XmlPortElementNotFound ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_P3_R5_C3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<Other xmlns="urn:z" xmlns:p="urn:xp"><Item xmlns="urn:xp"><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></Item></Other>'));
        Observer.Expect('import', 'error:The element <Items> cannot be found in the object description.|XmlPortElementNotFound ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_P3_R5_C4()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<Other xmlns="urn:z" xmlns:p="urn:xp"><p:Item><Code>R1</Code><Name>n1</Name><Qty>1</Qty></p:Item></Other>'));
        Observer.Expect('import', 'error:The element <Items> cannot be found in the object description.|XmlPortElementNotFound ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_P3_R6_C0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></Items>'));
        Observer.Expect('import', 'error:The element <Items> cannot be found in the object description.|XmlPortElementNotFound ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_P3_R6_C1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<Items xmlns:p="urn:xp"><Item><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></Items>'));
        Observer.Expect('import', 'error:The element <Items> cannot be found in the object description.|XmlPortElementNotFound ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_P3_R6_C2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<Items xmlns:p="urn:xp"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></Items>'));
        Observer.Expect('import', 'error:The element <Items> cannot be found in the object description.|XmlPortElementNotFound ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_P3_R6_C3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<Items xmlns:p="urn:xp"><Item xmlns="urn:xp"><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></Item></Items>'));
        Observer.Expect('import', 'error:The element <Items> cannot be found in the object description.|XmlPortElementNotFound ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_P3_R6_C4()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<Items xmlns:p="urn:xp"><p:Item><Code>R1</Code><Name>n1</Name><Qty>1</Qty></p:Item></Items>'));
        Observer.Expect('import', 'error:The element <Items> cannot be found in the object description.|XmlPortElementNotFound ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_P3_R7_C0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<Other xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></Other>'));
        Observer.Expect('import', 'error:The element <Items> cannot be found in the object description.|XmlPortElementNotFound ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_P3_R7_C1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<Other xmlns:p="urn:xp"><Item><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></Other>'));
        Observer.Expect('import', 'error:The element <Items> cannot be found in the object description.|XmlPortElementNotFound ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_P3_R7_C2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<Other xmlns:p="urn:xp"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></Other>'));
        Observer.Expect('import', 'error:The element <Items> cannot be found in the object description.|XmlPortElementNotFound ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_P3_R7_C3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<Other xmlns:p="urn:xp"><Item xmlns="urn:xp"><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></Item></Other>'));
        Observer.Expect('import', 'error:The element <Items> cannot be found in the object description.|XmlPortElementNotFound ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_P3_R7_C4()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62892, '<Other xmlns:p="urn:xp"><p:Item><Code>R1</Code><Name>n1</Name><Qty>1</Qty></p:Item></Other>'));
        Observer.Expect('import', 'error:The element <Items> cannot be found in the object description.|XmlPortElementNotFound ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_L3_R0_C0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure G_L3_R0_C1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp"><Item><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item''. List of possible elements expected: ''Item'' in namespace ''urn:xp'' as well as any element in namespace ''##other''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_L3_R0_C2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure G_L3_R0_C3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:xp"><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></Item></p:Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure G_L3_R0_C4()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Items xmlns:p="urn:xp"><p:Item><Code>R1</Code><Name>n1</Name><Qty>1</Qty></p:Item></p:Items>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Code''. List of possible elements expected: ''Code'' in namespace ''urn:xp'' as well as any element in namespace ''##other''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_L3_R1_C0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Other xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></p:Other>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The ''urn:xp:Other'' element is not declared.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_L3_R1_C1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Other xmlns:p="urn:xp"><Item><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Other>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The ''urn:xp:Other'' element is not declared.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_L3_R1_C2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Other xmlns:p="urn:xp"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Other>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The ''urn:xp:Other'' element is not declared.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_L3_R1_C3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Other xmlns:p="urn:xp"><Item xmlns="urn:xp"><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></Item></p:Other>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The ''urn:xp:Other'' element is not declared.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_L3_R1_C4()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<p:Other xmlns:p="urn:xp"><p:Item><Code>R1</Code><Name>n1</Name><Qty>1</Qty></p:Item></p:Other>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The ''urn:xp:Other'' element is not declared.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_L3_R2_C0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<Items xmlns="urn:xp" xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure G_L3_R2_C1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<Items xmlns="urn:xp" xmlns:p="urn:xp"><Item><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure G_L3_R2_C2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<Items xmlns="urn:xp" xmlns:p="urn:xp"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure G_L3_R2_C3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<Items xmlns="urn:xp" xmlns:p="urn:xp"><Item xmlns="urn:xp"><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></Item></Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure G_L3_R2_C4()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<Items xmlns="urn:xp" xmlns:p="urn:xp"><p:Item><Code>R1</Code><Name>n1</Name><Qty>1</Qty></p:Item></Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure G_L3_R3_C0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<Other xmlns="urn:xp" xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></Other>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The ''urn:xp:Other'' element is not declared.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_L3_R3_C1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<Other xmlns="urn:xp" xmlns:p="urn:xp"><Item><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></Other>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The ''urn:xp:Other'' element is not declared.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_L3_R3_C2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<Other xmlns="urn:xp" xmlns:p="urn:xp"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></Other>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The ''urn:xp:Other'' element is not declared.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_L3_R3_C3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<Other xmlns="urn:xp" xmlns:p="urn:xp"><Item xmlns="urn:xp"><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></Item></Other>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The ''urn:xp:Other'' element is not declared.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_L3_R3_C4()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<Other xmlns="urn:xp" xmlns:p="urn:xp"><p:Item><Code>R1</Code><Name>n1</Name><Qty>1</Qty></p:Item></Other>'));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The ''urn:xp:Other'' element is not declared.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_L3_R4_C0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<Items xmlns="urn:z" xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></Items>'));
        Observer.Expect('import', 'error:The element <Items> cannot be found in the object description.|XmlPortElementNotFound ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_L3_R4_C1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<Items xmlns="urn:z" xmlns:p="urn:xp"><Item><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></Items>'));
        Observer.Expect('import', 'error:The element <Items> cannot be found in the object description.|XmlPortElementNotFound ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_L3_R4_C2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<Items xmlns="urn:z" xmlns:p="urn:xp"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></Items>'));
        Observer.Expect('import', 'error:The element <Items> cannot be found in the object description.|XmlPortElementNotFound ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_L3_R4_C3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<Items xmlns="urn:z" xmlns:p="urn:xp"><Item xmlns="urn:xp"><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></Item></Items>'));
        Observer.Expect('import', 'error:The element <Items> cannot be found in the object description.|XmlPortElementNotFound ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_L3_R4_C4()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<Items xmlns="urn:z" xmlns:p="urn:xp"><p:Item><Code>R1</Code><Name>n1</Name><Qty>1</Qty></p:Item></Items>'));
        Observer.Expect('import', 'error:The element <Items> cannot be found in the object description.|XmlPortElementNotFound ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_L3_R5_C0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<Other xmlns="urn:z" xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></Other>'));
        Observer.Expect('import', 'error:The element <Items> cannot be found in the object description.|XmlPortElementNotFound ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_L3_R5_C1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<Other xmlns="urn:z" xmlns:p="urn:xp"><Item><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></Other>'));
        Observer.Expect('import', 'error:The element <Items> cannot be found in the object description.|XmlPortElementNotFound ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_L3_R5_C2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<Other xmlns="urn:z" xmlns:p="urn:xp"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></Other>'));
        Observer.Expect('import', 'error:The element <Items> cannot be found in the object description.|XmlPortElementNotFound ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_L3_R5_C3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<Other xmlns="urn:z" xmlns:p="urn:xp"><Item xmlns="urn:xp"><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></Item></Other>'));
        Observer.Expect('import', 'error:The element <Items> cannot be found in the object description.|XmlPortElementNotFound ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_L3_R5_C4()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<Other xmlns="urn:z" xmlns:p="urn:xp"><p:Item><Code>R1</Code><Name>n1</Name><Qty>1</Qty></p:Item></Other>'));
        Observer.Expect('import', 'error:The element <Items> cannot be found in the object description.|XmlPortElementNotFound ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_L3_R6_C0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure G_L3_R6_C1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<Items xmlns:p="urn:xp"><Item><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure G_L3_R6_C2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<Items xmlns:p="urn:xp"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure G_L3_R6_C3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<Items xmlns:p="urn:xp"><Item xmlns="urn:xp"><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></Item></Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure G_L3_R6_C4()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<Items xmlns:p="urn:xp"><p:Item><Code>R1</Code><Name>n1</Name><Qty>1</Qty></p:Item></Items>'));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure G_L3_R7_C0()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<Other xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></Other>'));
        Observer.Expect('import', 'error:The element <Items> cannot be found in the object description.|XmlPortElementNotFound ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_L3_R7_C1()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<Other xmlns:p="urn:xp"><Item><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></Other>'));
        Observer.Expect('import', 'error:The element <Items> cannot be found in the object description.|XmlPortElementNotFound ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_L3_R7_C2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<Other xmlns:p="urn:xp"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></Other>'));
        Observer.Expect('import', 'error:The element <Items> cannot be found in the object description.|XmlPortElementNotFound ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_L3_R7_C3()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<Other xmlns:p="urn:xp"><Item xmlns="urn:xp"><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></Item></Other>'));
        Observer.Expect('import', 'error:The element <Items> cannot be found in the object description.|XmlPortElementNotFound ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure G_L3_R7_C4()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.Import(62897, '<Other xmlns:p="urn:xp"><p:Item><Code>R1</Code><Name>n1</Name><Qty>1</Qty></p:Item></Other>'));
        Observer.Expect('import', 'error:The element <Items> cannot be found in the object description.|XmlPortElementNotFound ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

}

codeunit 62932 "LT XpM Axis H1"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Lf(): Text
    var
        C: Text[1];
    begin
        C[1] := 10;
        exit(C);
    end;

    [Test]
    procedure H_ord_P3_name1_ctl()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Name>n1</p:Name><p:Code>R1</p:Code><p:Qty>1</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Name'' in namespace ''urn:xp''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H_ord_P3_name1_dflt()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><Name xmlns="urn:xp">n1</Name><p:Code>R1</p:Code><p:Qty>1</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Name'' in namespace ''urn:xp''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H_ord_P3_name1_x()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><x:Name xmlns:x="urn:xp">n1</x:Name><p:Code>R1</p:Code><p:Qty>1</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Name'' in namespace ''urn:xp''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H_ord_P3_code2_dflt()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><Code xmlns="urn:xp">R1</Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Code'' in namespace ''urn:xp''. List of possible elements expected: ''Name'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H_ord_L3_name1_ctl()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Name>n1</p:Name><p:Code>R1</p:Code><p:Qty>1</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Name'' in namespace ''urn:xp''. List of possible elements expected: ''Code'' in namespace ''urn:xp'' as well as any element in namespace ''##other''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H_ord_L3_name1_dflt()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><Name xmlns="urn:xp">n1</Name><p:Code>R1</p:Code><p:Qty>1</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Name'' in namespace ''urn:xp''. List of possible elements expected: ''Code'' in namespace ''urn:xp'' as well as any element in namespace ''##other''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H_ord_L3_code2_dflt()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><Code xmlns="urn:xp">R1</Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Code'' in namespace ''urn:xp''. List of possible elements expected: ''Name'' in namespace ''urn:xp'' as well as any element in namespace ''##other''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H_trg_err_ctl()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62930, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></p:Items>', 1));
        Observer.Expect('import', 'error:init boom|Dialog ## rows=S0=s:0:0; ## trace=init 1,');
        Observer.Verify();
    end;

    [Test]
    procedure H_trg_err_f2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62930, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xp">n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>', 1));
        Observer.Expect('import', 'error:init boom|Dialog ## rows=S0=s:0:0; ## trace=init 1,');
        Observer.Verify();
    end;

    [Test]
    procedure H_trg_err_tp()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62930, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>', 1));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H_brk1_r2_ctl()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62899, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>', 1));
        Observer.Expect('import', 'ok ## rows=S0=s:0:0; ## trace=init 1,');
        Observer.Verify();
    end;

    [Test]
    procedure H_brk1_r2_fz()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62899, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><Name xmlns="urn:z">n2</Name><p:Qty>2</p:Qty></p:Item></p:Items>', 1));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Name'' in namespace ''urn:z''. List of possible elements expected: ''Name'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=init 1,');
        Observer.Verify();
    end;

    [Test]
    procedure H_brk1_r2_fzp()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62899, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><z:Name xmlns:z="urn:z">n2</z:Name><p:Qty>2</p:Qty></p:Item></p:Items>', 1));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Name'' in namespace ''urn:z''. List of possible elements expected: ''Name'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=init 1,');
        Observer.Verify();
    end;

    [Test]
    procedure H_brk1_r2_order()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62899, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Name>n2</p:Name><p:Code>R2</p:Code><p:Qty>2</p:Qty></p:Item></p:Items>', 1));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Name'' in namespace ''urn:xp''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=init 1,');
        Observer.Verify();
    end;

    [Test]
    procedure H_brk1_r2_tpz()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62899, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:z"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item></p:Items>', 1));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:z''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=init 1,');
        Observer.Verify();
    end;

    [Test]
    procedure H_brk1_bogus_root()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62899, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Bogus/></p:Items>', 1));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Bogus'' in namespace ''urn:xp''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=init 1,');
        Observer.Verify();
    end;

    [Test]
    procedure H_brk1_bogus_row()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62899, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Bogus/></p:Item></p:Items>', 1));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Bogus'' in namespace ''urn:xp''. List of possible elements expected: ''Name'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=init 1,');
        Observer.Verify();
    end;

    [Test]
    procedure H_fo_ctl()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62929, '<Items xmlns:p="urn:xp"><Item><p:Code>Q1</p:Code><p:Name>n</p:Name></Item></Items>', 0));
        Observer.Expect('import', 'ok ## rows=Q1=n:0:0;S0=s:0:0; ## trace=V.Name n,BeforeInsert Q1,T.OnInsert Q1,S.OnAfterInsert Q1,AfterInsert Q1,');
        Observer.Verify();
    end;

    [Test]
    procedure H_fo_x_row()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62929, '<Items xmlns:p="urn:xp"><Item xmlns:x="urn:xp"><x:Code>Q1</x:Code><p:Name>n</p:Name></Item></Items>', 0));
        Observer.Expect('import', 'error:The Element <Code> is expected by Min Occurs value: Once. Element received: <x:Code>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H_fo_x_field()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62929, '<Items xmlns:p="urn:xp"><Item><x:Code xmlns:x="urn:xp">Q1</x:Code><p:Name>n</p:Name></Item></Items>', 0));
        Observer.Expect('import', 'error:The Element <Code> is expected by Min Occurs value: Once. Element received: <x:Code>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H_fo_q_same()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62929, '<Items xmlns:p="urn:xp" xmlns:q="urn:xp"><Item><q:Code>Q1</q:Code><p:Name>n</p:Name></Item></Items>', 0));
        Observer.Expect('import', 'error:The Element <Code> is expected by Min Occurs value: Once. Element received: <q:Code>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H_fo_dflt_field()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62929, '<Items xmlns:p="urn:xp"><Item><Code xmlns="urn:xp">Q1</Code><p:Name>n</p:Name></Item></Items>', 0));
        Observer.Expect('import', 'error:The Element <Code> is expected by Min Occurs value: Once. Element received: <Code>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H_fo_dflt_row()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62929, '<Items xmlns:p="urn:xp"><Item xmlns="urn:xp"><Code>Q1</Code><Name>n</Name></Item></Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' has invalid child element ''Item'' in namespace ''urn:xp''. List of possible elements expected: ''Item''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H_emp_P3_dflt()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item xmlns=""><p:Code>R1</p:Code><Name xmlns="urn:xp">n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H_emp_P3_plain()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item xmlns=""><p:Code>R1</p:Code><Name>n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Name''. List of possible elements expected: ''Name'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H_emp_L3_dflt()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item xmlns=""><p:Code>R1</p:Code><Name xmlns="urn:xp">n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure H_emp_L3_plain()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item xmlns=""><p:Code>R1</p:Code><Name>n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Name''. List of possible elements expected: ''Name'' in namespace ''urn:xp'' as well as any element in namespace ''##other''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H_gate_tp_other()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:other"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:other''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H_gate_f2_other()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:other">n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Name'' in namespace ''urn:other''. List of possible elements expected: ''Name'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H_gate_tp_other_lax()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item xmlns="urn:other"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has incomplete content. List of possible elements expected: ''Item'' in namespace ''urn:xp'' as well as any element in namespace ''##other''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H_gate_attr_row()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item a="1" xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The ''a'' attribute is not declared.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H_gate_attr_row_lax()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><Item a="1" xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The ''a'' attribute is not declared.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H_gate_ws_dflt()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq">' + Lf() + '  <Item xmlns="urn:xp">' + Lf() + '    <Code>R1</Code>' + Lf() + '    <Name>n1</Name>' + Lf() + '    <Qty>1</Qty>' + Lf() + '  </Item>' + Lf() + '</p:Items>', 0));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H_gate_ws_dflt_lax()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq">' + Lf() + '  <Item xmlns="urn:xp">' + Lf() + '    <Code>R1</Code>' + Lf() + '    <Name>n1</Name>' + Lf() + '    <Qty>1</Qty>' + Lf() + '  </Item>' + Lf() + '</p:Items>', 0));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure H_gate_ws_ctl()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq">' + Lf() + '  <p:Item>' + Lf() + '    <p:Code>R1</p:Code>' + Lf() + '    <p:Name>n1</p:Name>' + Lf() + '    <p:Qty>1</p:Qty>' + Lf() + '  </p:Item>' + Lf() + '</p:Items>', 0));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure H_dup_L3_5rows()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R1</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item><p:Item><p:Code>R5</p:Code><p:Name>n5</p:Name><p:Qty>5</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'error:The record in table LT XpM Item already exists. Identification fields and values: Code=''R1''|DB:RecordExists ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R1,S.OnAfterInsert R1,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,V.Name n5,V.Qty 5,T.OnInsert R5,');
        Observer.Verify();
    end;

    [Test]
    procedure H_dup_L3_6rows()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62897, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R1</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item><p:Item><p:Code>R5</p:Code><p:Name>n5</p:Name><p:Qty>5</p:Qty></p:Item><p:Item><p:Code>R6</p:Code><p:Name>n6</p:Name><p:Qty>6</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'error:The record in table LT XpM Item already exists. Identification fields and values: Code=''R1''|DB:RecordExists ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R1,S.OnAfterInsert R1,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,V.Name n5,V.Qty 5,T.OnInsert R5,');
        Observer.Verify();
    end;

    [Test]
    procedure H_dup_P3_5rows()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R1</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item><p:Item><p:Code>R5</p:Code><p:Name>n5</p:Name><p:Qty>5</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'error:The record in table LT XpM Item already exists. Identification fields and values: Code=''R1''|DB:RecordExists ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R1,S.OnAfterInsert R1,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,V.Name n5,V.Qty 5,T.OnInsert R5,');
        Observer.Verify();
    end;

    [Test]
    procedure H_dup_P3_6rows()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62892, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R1</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item><p:Item><p:Code>R3</p:Code><p:Name>n3</p:Name><p:Qty>3</p:Qty></p:Item><p:Item><p:Code>R4</p:Code><p:Name>n4</p:Name><p:Qty>4</p:Qty></p:Item><p:Item><p:Code>R5</p:Code><p:Name>n5</p:Name><p:Qty>5</p:Qty></p:Item><p:Item><p:Code>R6</p:Code><p:Name>n6</p:Name><p:Qty>6</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'error:The record in table LT XpM Item already exists. Identification fields and values: Code=''R1''|DB:RecordExists ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R1,S.OnAfterInsert R1,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,V.Name n5,V.Qty 5,T.OnInsert R5,');
        Observer.Verify();
    end;

    [Test]
    procedure H_dup_NoNs_5rows()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62931, '<Items><Item><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item><Item><Code>R1</Code><Name>n2</Name><Qty>2</Qty></Item><Item><Code>R3</Code><Name>n3</Name><Qty>3</Qty></Item><Item><Code>R4</Code><Name>n4</Name><Qty>4</Qty></Item><Item><Code>R5</Code><Name>n5</Name><Qty>5</Qty></Item></Items>', 0));
        Observer.Expect('import', 'error:The record in table LT XpM Item already exists. Identification fields and values: Code=''R1''|DB:RecordExists ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R1,S.OnAfterInsert R1,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,V.Name n5,V.Qty 5,T.OnInsert R5,');
        Observer.Verify();
    end;

    [Test]
    procedure H_dup_NoNs_6rows()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62931, '<Items><Item><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item><Item><Code>R1</Code><Name>n2</Name><Qty>2</Qty></Item><Item><Code>R3</Code><Name>n3</Name><Qty>3</Qty></Item><Item><Code>R4</Code><Name>n4</Name><Qty>4</Qty></Item><Item><Code>R5</Code><Name>n5</Name><Qty>5</Qty></Item><Item><Code>R6</Code><Name>n6</Name><Qty>6</Qty></Item></Items>', 0));
        Observer.Expect('import', 'error:The record in table LT XpM Item already exists. Identification fields and values: Code=''R1''|DB:RecordExists ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R1,S.OnAfterInsert R1,V.Name n3,V.Qty 3,T.OnInsert R3,S.OnAfterInsert R3,V.Name n4,V.Qty 4,T.OnInsert R4,S.OnAfterInsert R4,V.Name n5,V.Qty 5,T.OnInsert R5,');
        Observer.Verify();
    end;
}

codeunit 62941 "LT XpM Axis H2"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Lf(): Text
    var
        C: Text[1];
    begin
        C[1] := 10;
        exit(C);
    end;

    [Test]
    procedure H2_op_ctl()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62933, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure H2_opl_ctl()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62934, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure H2_op_tp_xp()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62933, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>', 0));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_opl_tp_xp()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62934, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>', 0));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure H2_op_tp_xp_pf()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62933, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:xp"><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></Item></p:Items>', 0));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_opl_tp_xp_pf()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62934, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:xp"><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></Item></p:Items>', 0));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure H2_op_tp_other()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62933, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:other"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:other''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_opl_tp_other()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62934, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:other"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has incomplete content. List of possible elements expected: ''Item'' in namespace ''urn:xp'' as well as any element in namespace ''##other''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_op_tp_xq()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62933, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:xq"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:xq''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_opl_tp_xq()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62934, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:xq"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has incomplete content. List of possible elements expected: ''Item'' in namespace ''urn:xp'' as well as any element in namespace ''##other''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_op_tp_y_empty()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62933, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:y"/></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:y''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_opl_tp_y_empty()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62934, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:y"/></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has incomplete content. List of possible elements expected: ''Item'' in namespace ''urn:xp'' as well as any element in namespace ''##other''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_op_tp_other_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62933, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:other"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:other''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure H2_opl_tp_other_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62934, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:other"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item></p:Items>', 0));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure H2_op_tp_xp_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62933, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item></p:Items>', 0));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure H2_opl_tp_xp_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62934, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item></p:Items>', 0));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,');
        Observer.Verify();
    end;

    [Test]
    procedure H2_op_f1_other()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62933, '<p:Items xmlns:p="urn:xp"><p:Item><Code xmlns="urn:other">R1</Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Code'' in namespace ''urn:other''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_opl_f1_other()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62934, '<p:Items xmlns:p="urn:xp"><p:Item><Code xmlns="urn:other">R1</Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Name'' in namespace ''urn:xp''. List of possible elements expected: ''Code'' in namespace ''urn:xp'' as well as any element in namespace ''##other''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_op_f2_other()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62933, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:other">n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Name'' in namespace ''urn:other''. List of possible elements expected: ''Name'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_opl_f2_other()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62934, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:other">n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Qty'' in namespace ''urn:xp''. List of possible elements expected: ''Name'' in namespace ''urn:xp'' as well as any element in namespace ''##other''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_op_f3_other()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62933, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><Qty xmlns="urn:other">1</Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Qty'' in namespace ''urn:other''. List of possible elements expected: ''Qty'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=V.Name n1,');
        Observer.Verify();
    end;

    [Test]
    procedure H2_opl_f3_other()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62934, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><Qty xmlns="urn:other">1</Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has incomplete content. List of possible elements expected: ''Qty'' in namespace ''urn:xp'' as well as any element in namespace ''##other''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=V.Name n1,');
        Observer.Verify();
    end;

    [Test]
    procedure H2_op_f2_xq()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62933, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xq">n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Name'' in namespace ''urn:xq''. List of possible elements expected: ''Name'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_opl_f2_xq()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62934, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xq">n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Qty'' in namespace ''urn:xp''. List of possible elements expected: ''Name'' in namespace ''urn:xp'' as well as any element in namespace ''##other''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_op_f2_xp()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62933, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xp">n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_opl_f2_xp()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62934, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xp">n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure H2_op_f2_other_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62933, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><Name xmlns="urn:other">n2</Name><p:Qty>2</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Name'' in namespace ''urn:other''. List of possible elements expected: ''Name'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure H2_opl_f2_other_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62934, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><Name xmlns="urn:other">n2</Name><p:Qty>2</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Qty'' in namespace ''urn:xp''. List of possible elements expected: ''Name'' in namespace ''urn:xp'' as well as any element in namespace ''##other''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure H2_op_ws_ctl()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62933, '<p:Items xmlns:p="urn:xp">' + Lf() + '  <p:Item>' + Lf() + '    <p:Code>R1</p:Code>' + Lf() + '    <p:Name>n1</p:Name>' + Lf() + '    <p:Qty>1</p:Qty>' + Lf() + '  </p:Item>' + Lf() + '</p:Items>', 0));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure H2_opl_ws_ctl()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62934, '<p:Items xmlns:p="urn:xp">' + Lf() + '  <p:Item>' + Lf() + '    <p:Code>R1</p:Code>' + Lf() + '    <p:Name>n1</p:Name>' + Lf() + '    <p:Qty>1</p:Qty>' + Lf() + '  </p:Item>' + Lf() + '</p:Items>', 0));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure H2_op_ws_tp()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62933, '<p:Items xmlns:p="urn:xp">' + Lf() + '  <Item xmlns="urn:xp">' + Lf() + '    <Code>R1</Code>' + Lf() + '    <Name>n1</Name>' + Lf() + '    <Qty>1</Qty>' + Lf() + '  </Item>' + Lf() + '</p:Items>', 0));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_opl_ws_tp()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62934, '<p:Items xmlns:p="urn:xp">' + Lf() + '  <Item xmlns="urn:xp">' + Lf() + '    <Code>R1</Code>' + Lf() + '    <Name>n1</Name>' + Lf() + '    <Qty>1</Qty>' + Lf() + '  </Item>' + Lf() + '</p:Items>', 0));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure H2_op_ws_tp_other()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62933, '<p:Items xmlns:p="urn:xp">' + Lf() + '  <Item xmlns="urn:other">' + Lf() + '    <Code>R1</Code>' + Lf() + '    <Name>n1</Name>' + Lf() + '    <Qty>1</Qty>' + Lf() + '  </Item>' + Lf() + '</p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:other''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_opl_ws_tp_other()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62934, '<p:Items xmlns:p="urn:xp">' + Lf() + '  <Item xmlns="urn:other">' + Lf() + '    <Code>R1</Code>' + Lf() + '    <Name>n1</Name>' + Lf() + '    <Qty>1</Qty>' + Lf() + '  </Item>' + Lf() + '</p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has incomplete content. List of possible elements expected: ''Item'' in namespace ''urn:xp'' as well as any element in namespace ''##other''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_op_ws_f2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62933, '<p:Items xmlns:p="urn:xp">' + Lf() + '  <p:Item>' + Lf() + '    <p:Code>R1</p:Code>' + Lf() + '    <Name xmlns="urn:xp">n1</Name>' + Lf() + '    <p:Qty>1</p:Qty>' + Lf() + '  </p:Item>' + Lf() + '</p:Items>', 0));
        Observer.Expect('import', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_opl_ws_f2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62934, '<p:Items xmlns:p="urn:xp">' + Lf() + '  <p:Item>' + Lf() + '    <p:Code>R1</p:Code>' + Lf() + '    <Name xmlns="urn:xp">n1</Name>' + Lf() + '    <p:Qty>1</p:Qty>' + Lf() + '  </p:Item>' + Lf() + '</p:Items>', 0));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure H2_op_ws_tp_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62933, '<p:Items xmlns:p="urn:xp">' + Lf() + '  <p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item>' + Lf() + '  <Item xmlns="urn:xp">' + Lf() + '    <Code>R2</Code>' + Lf() + '    <Name>n2</Name>' + Lf() + '    <Qty>2</Qty>' + Lf() + '  </Item>' + Lf() + '</p:Items>', 0));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure H2_opl_ws_tp_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62934, '<p:Items xmlns:p="urn:xp">' + Lf() + '  <p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item>' + Lf() + '  <Item xmlns="urn:xp">' + Lf() + '    <Code>R2</Code>' + Lf() + '    <Name>n2</Name>' + Lf() + '    <Qty>2</Qty>' + Lf() + '  </Item>' + Lf() + '</p:Items>', 0));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,');
        Observer.Verify();
    end;

    [Test]
    procedure H2_op_emp_f2_dflt()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62933, '<p:Items xmlns:p="urn:xp"><p:Item xmlns=""><p:Code>R1</p:Code><Name xmlns="urn:xp">n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'error:The Element <Name> is expected by Min Occurs value: Once. Element received: <Name>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_opl_emp_f2_dflt()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62934, '<p:Items xmlns:p="urn:xp"><p:Item xmlns=""><p:Code>R1</p:Code><Name xmlns="urn:xp">n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure H2_op_emp_f2_plain()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62933, '<p:Items xmlns:p="urn:xp"><p:Item xmlns=""><p:Code>R1</p:Code><Name>n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Name''. List of possible elements expected: ''Name'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_opl_emp_f2_plain()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62934, '<p:Items xmlns:p="urn:xp"><p:Item xmlns=""><p:Code>R1</p:Code><Name>n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Name''. List of possible elements expected: ''Name'' in namespace ''urn:xp'' as well as any element in namespace ''##other''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_op_emp_tp_plain()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62933, '<p:Items xmlns:p="urn:xp"><Item xmlns=""><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_opl_emp_tp_plain()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62934, '<p:Items xmlns:p="urn:xp"><Item xmlns=""><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item''. List of possible elements expected: ''Item'' in namespace ''urn:xp'' as well as any element in namespace ''##other''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_op_emp_tp_pf()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62933, '<p:Items xmlns:p="urn:xp"><Item xmlns=""><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_opl_emp_tp_pf()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62934, '<p:Items xmlns:p="urn:xp"><Item xmlns=""><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item''. List of possible elements expected: ''Item'' in namespace ''urn:xp'' as well as any element in namespace ''##other''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_op_emp_p_row_pf()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62933, '<p:Items xmlns:p="urn:xp"><p:Item xmlns=""><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure H2_opl_emp_p_row_pf()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62934, '<p:Items xmlns:p="urn:xp"><p:Item xmlns=""><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure H2_op_attr_tp()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62933, '<p:Items xmlns:p="urn:xp"><Item a="1" xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The ''a'' attribute is not declared.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_opl_attr_tp()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62934, '<p:Items xmlns:p="urn:xp"><Item a="1" xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The ''a'' attribute is not declared.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_op_attr_tp_other()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62933, '<p:Items xmlns:p="urn:xp"><Item a="1" xmlns="urn:other"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:other''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_opl_attr_tp_other()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62934, '<p:Items xmlns:p="urn:xp"><Item a="1" xmlns="urn:other"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has incomplete content. List of possible elements expected: ''Item'' in namespace ''urn:xp'' as well as any element in namespace ''##other''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_op_attr_tp_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62933, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item a="1" xmlns="urn:xp"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The ''a'' attribute is not declared.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure H2_opl_attr_tp_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62934, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item a="1" xmlns="urn:xp"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The ''a'' attribute is not declared.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure H2_op_attr_f2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62933, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xp" a="1">n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The ''a'' attribute is not declared.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_opl_attr_f2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62934, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><Name xmlns="urn:xp" a="1">n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The ''a'' attribute is not declared.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_op_attr_p_row()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62933, '<p:Items xmlns:p="urn:xp"><p:Item a="1"><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The ''a'' attribute is not declared.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_opl_attr_p_row()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62934, '<p:Items xmlns:p="urn:xp"><p:Item a="1"><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The ''a'' attribute is not declared.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_op_attr_p_field()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62933, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code a="1">R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The ''a'' attribute is not declared.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_opl_attr_p_field()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62934, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code a="1">R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The ''a'' attribute is not declared.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_op_text_tp()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62933, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:xp">x<Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>', 0));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_opl_text_tp()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62934, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:xp">x<Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' cannot contain text. List of possible elements expected: ''Code'' in namespace ''urn:xp'' as well as any element in namespace ''##other''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_op_text_f2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62933, '<p:Items xmlns:p="urn:xp"><p:Item>x<p:Code>R1</p:Code><Name xmlns="urn:xp">n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' cannot contain text. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_opl_text_f2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62934, '<p:Items xmlns:p="urn:xp"><p:Item>x<p:Code>R1</p:Code><Name xmlns="urn:xp">n1</Name><p:Qty>1</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' cannot contain text. List of possible elements expected: ''Code'' in namespace ''urn:xp'' as well as any element in namespace ''##other''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_op_text_p_row()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62933, '<p:Items xmlns:p="urn:xp"><p:Item>x<p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' cannot contain text. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_opl_text_p_row()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62934, '<p:Items xmlns:p="urn:xp"><p:Item>x<p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' cannot contain text. List of possible elements expected: ''Code'' in namespace ''urn:xp'' as well as any element in namespace ''##other''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_op_below_tp()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62933, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:xp"><Code><b/></Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>', 0));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_opl_below_tp()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62934, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:xp"><Code><b/></Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''urn:xp:Code'' cannot contain child element ''urn:xp:b'' because the parent element''s content model is text only.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_op_below_p_field()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62933, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code xmlns="urn:xp"><x/></p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''urn:xp:Code'' cannot contain child element ''urn:xp:x'' because the parent element''s content model is text only.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_opl_below_p_field()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62934, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code xmlns="urn:xp"><x/></p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''urn:xp:Code'' cannot contain child element ''urn:xp:x'' because the parent element''s content model is text only.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_opt_tp_xp()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62939, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>', 0));
        Observer.Expect('import', 'error:The Element <Item> is expected by Min Occurs value: Once. Element received: <Item>.|XmlPortMetadata ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_optl_tp_xp()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62940, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:xp"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>', 0));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure H2_opt_tp_xp_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62939, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item></p:Items>', 0));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure H2_optl_tp_xp_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62940, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item></p:Items>', 0));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;R2=n2:2:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,V.Name n2,V.Qty 2,T.OnInsert R2,S.OnAfterInsert R2,');
        Observer.Verify();
    end;

    [Test]
    procedure H2_opt_tp_other()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62939, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:other"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:other''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_optl_tp_other()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62940, '<p:Items xmlns:p="urn:xp"><Item xmlns="urn:other"><Code>R1</Code><Name>n1</Name><Qty>1</Qty></Item></p:Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has incomplete content. List of possible elements expected: ''Item'' in namespace ''urn:xp'' as well as any element in namespace ''##other''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_opt_ctl()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62939, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure H2_optl_ctl()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62940, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item></p:Items>', 0));
        Observer.Expect('import', 'ok ## rows=R1=n1:1:0;S0=s:0:0; ## trace=V.Name n1,V.Qty 1,T.OnInsert R1,S.OnAfterInsert R1,');
        Observer.Verify();
    end;

    [Test]
    procedure H2_fol_ctl()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62935, '<Items xmlns:p="urn:xp"><Item><p:Code>Q1</p:Code><p:Name>n</p:Name></Item></Items>', 0));
        Observer.Expect('import', 'error:Wildcard ''##other'' allows element ''urn:xp:Code'', and causes the content model to become ambiguous. A content model must be formed such that during validation of an element information item sequence, the particle contained directly, indirectly or implicitly therein with which to attempt to validate each item in the sequence in turn can be uniquely determined without examining the content or attributes of that item, and without any information about the items in the remainder of the sequence.|XmlPortImport:XmlSchema ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_fol_x_row()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62935, '<Items xmlns:p="urn:xp"><Item xmlns:x="urn:xp"><x:Code>Q1</x:Code><p:Name>n</p:Name></Item></Items>', 0));
        Observer.Expect('import', 'error:Wildcard ''##other'' allows element ''urn:xp:Code'', and causes the content model to become ambiguous. A content model must be formed such that during validation of an element information item sequence, the particle contained directly, indirectly or implicitly therein with which to attempt to validate each item in the sequence in turn can be uniquely determined without examining the content or attributes of that item, and without any information about the items in the remainder of the sequence.|XmlPortImport:XmlSchema ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_fol_x_field()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62935, '<Items xmlns:p="urn:xp"><Item><x:Code xmlns:x="urn:xp">Q1</x:Code><p:Name>n</p:Name></Item></Items>', 0));
        Observer.Expect('import', 'error:Wildcard ''##other'' allows element ''urn:xp:Code'', and causes the content model to become ambiguous. A content model must be formed such that during validation of an element information item sequence, the particle contained directly, indirectly or implicitly therein with which to attempt to validate each item in the sequence in turn can be uniquely determined without examining the content or attributes of that item, and without any information about the items in the remainder of the sequence.|XmlPortImport:XmlSchema ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_fol_q_same()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62935, '<Items xmlns:p="urn:xp" xmlns:q="urn:xp"><Item><q:Code>Q1</q:Code><p:Name>n</p:Name></Item></Items>', 0));
        Observer.Expect('import', 'error:Wildcard ''##other'' allows element ''urn:xp:Code'', and causes the content model to become ambiguous. A content model must be formed such that during validation of an element information item sequence, the particle contained directly, indirectly or implicitly therein with which to attempt to validate each item in the sequence in turn can be uniquely determined without examining the content or attributes of that item, and without any information about the items in the remainder of the sequence.|XmlPortImport:XmlSchema ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_fol_dflt_field()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62935, '<Items xmlns:p="urn:xp"><Item><Code xmlns="urn:xp">Q1</Code><p:Name>n</p:Name></Item></Items>', 0));
        Observer.Expect('import', 'error:Wildcard ''##other'' allows element ''urn:xp:Code'', and causes the content model to become ambiguous. A content model must be formed such that during validation of an element information item sequence, the particle contained directly, indirectly or implicitly therein with which to attempt to validate each item in the sequence in turn can be uniquely determined without examining the content or attributes of that item, and without any information about the items in the remainder of the sequence.|XmlPortImport:XmlSchema ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_fol_dflt_row()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62935, '<Items xmlns:p="urn:xp"><Item xmlns="urn:xp"><Code>Q1</Code><Name>n</Name></Item></Items>', 0));
        Observer.Expect('import', 'error:Wildcard ''##other'' allows element ''urn:xp:Code'', and causes the content model to become ambiguous. A content model must be formed such that during validation of an element information item sequence, the particle contained directly, indirectly or implicitly therein with which to attempt to validate each item in the sequence in turn can be uniquely determined without examining the content or attributes of that item, and without any information about the items in the remainder of the sequence.|XmlPortImport:XmlSchema ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_fo_f1_other()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62929, '<Items xmlns:p="urn:xp"><Item><p:Code xmlns:p="urn:other">Q1</p:Code><p:Name>n</p:Name></Item></Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' has invalid child element ''Code'' in namespace ''urn:other''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_fol_f1_other()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62935, '<Items xmlns:p="urn:xp"><Item><p:Code xmlns:p="urn:other">Q1</p:Code><p:Name>n</p:Name></Item></Items>', 0));
        Observer.Expect('import', 'error:Wildcard ''##other'' allows element ''urn:xp:Code'', and causes the content model to become ambiguous. A content model must be formed such that during validation of an element information item sequence, the particle contained directly, indirectly or implicitly therein with which to attempt to validate each item in the sequence in turn can be uniquely determined without examining the content or attributes of that item, and without any information about the items in the remainder of the sequence.|XmlPortImport:XmlSchema ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_fo_f2_other()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62929, '<Items xmlns:p="urn:xp"><Item><p:Code>Q1</p:Code><p:Name xmlns:p="urn:other">n</p:Name></Item></Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' has invalid child element ''Name'' in namespace ''urn:other''. List of possible elements expected: ''Name'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_fol_f2_other()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62935, '<Items xmlns:p="urn:xp"><Item><p:Code>Q1</p:Code><p:Name xmlns:p="urn:other">n</p:Name></Item></Items>', 0));
        Observer.Expect('import', 'error:Wildcard ''##other'' allows element ''urn:xp:Code'', and causes the content model to become ambiguous. A content model must be formed such that during validation of an element information item sequence, the particle contained directly, indirectly or implicitly therein with which to attempt to validate each item in the sequence in turn can be uniquely determined without examining the content or attributes of that item, and without any information about the items in the remainder of the sequence.|XmlPortImport:XmlSchema ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_fo_both_other()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62929, '<Items xmlns:p="urn:xp"><Item><p:Code xmlns:p="urn:other">Q1</p:Code><p:Name xmlns:p="urn:other">n</p:Name></Item></Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' has invalid child element ''Code'' in namespace ''urn:other''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_fol_both_other()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62935, '<Items xmlns:p="urn:xp"><Item><p:Code xmlns:p="urn:other">Q1</p:Code><p:Name xmlns:p="urn:other">n</p:Name></Item></Items>', 0));
        Observer.Expect('import', 'error:Wildcard ''##other'' allows element ''urn:xp:Code'', and causes the content model to become ambiguous. A content model must be formed such that during validation of an element information item sequence, the particle contained directly, indirectly or implicitly therein with which to attempt to validate each item in the sequence in turn can be uniquely determined without examining the content or attributes of that item, and without any information about the items in the remainder of the sequence.|XmlPortImport:XmlSchema ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_fo_row_other()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62929, '<Items xmlns:p="urn:xp"><Item xmlns:p="urn:other"><p:Code>Q1</p:Code><p:Name>n</p:Name></Item></Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' has invalid child element ''Code'' in namespace ''urn:other''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_fol_row_other()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62935, '<Items xmlns:p="urn:xp"><Item xmlns:p="urn:other"><p:Code>Q1</p:Code><p:Name>n</p:Name></Item></Items>', 0));
        Observer.Expect('import', 'error:Wildcard ''##other'' allows element ''urn:xp:Code'', and causes the content model to become ambiguous. A content model must be formed such that during validation of an element information item sequence, the particle contained directly, indirectly or implicitly therein with which to attempt to validate each item in the sequence in turn can be uniquely determined without examining the content or attributes of that item, and without any information about the items in the remainder of the sequence.|XmlPortImport:XmlSchema ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_fo_root_other()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62929, '<Items xmlns:p="urn:other"><Item><p:Code>Q1</p:Code><p:Name>n</p:Name></Item></Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' has invalid child element ''Code'' in namespace ''urn:other''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_fol_root_other()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62935, '<Items xmlns:p="urn:other"><Item><p:Code>Q1</p:Code><p:Name>n</p:Name></Item></Items>', 0));
        Observer.Expect('import', 'error:Wildcard ''##other'' allows element ''urn:xp:Code'', and causes the content model to become ambiguous. A content model must be formed such that during validation of an element information item sequence, the particle contained directly, indirectly or implicitly therein with which to attempt to validate each item in the sequence in turn can be uniquely determined without examining the content or attributes of that item, and without any information about the items in the remainder of the sequence.|XmlPortImport:XmlSchema ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_fo_x_other()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62929, '<Items xmlns:p="urn:xp"><Item><x:Code xmlns:x="urn:other">Q1</x:Code><p:Name>n</p:Name></Item></Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' has invalid child element ''Code'' in namespace ''urn:other''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_fol_x_other()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62935, '<Items xmlns:p="urn:xp"><Item><x:Code xmlns:x="urn:other">Q1</x:Code><p:Name>n</p:Name></Item></Items>', 0));
        Observer.Expect('import', 'error:Wildcard ''##other'' allows element ''urn:xp:Code'', and causes the content model to become ambiguous. A content model must be formed such that during validation of an element information item sequence, the particle contained directly, indirectly or implicitly therein with which to attempt to validate each item in the sequence in turn can be uniquely determined without examining the content or attributes of that item, and without any information about the items in the remainder of the sequence.|XmlPortImport:XmlSchema ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_fo_f1_other_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62929, '<Items xmlns:p="urn:xp"><Item><p:Code>Q0</p:Code><p:Name>m</p:Name></Item><Item><p:Code xmlns:p="urn:other">Q1</p:Code><p:Name>n</p:Name></Item></Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' has invalid child element ''Code'' in namespace ''urn:other''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=V.Name m,BeforeInsert Q0,T.OnInsert Q0,S.OnAfterInsert Q0,AfterInsert Q0,');
        Observer.Verify();
    end;

    [Test]
    procedure H2_fol_f1_other_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62935, '<Items xmlns:p="urn:xp"><Item><p:Code>Q0</p:Code><p:Name>m</p:Name></Item><Item><p:Code xmlns:p="urn:other">Q1</p:Code><p:Name>n</p:Name></Item></Items>', 0));
        Observer.Expect('import', 'error:Wildcard ''##other'' allows element ''urn:xp:Code'', and causes the content model to become ambiguous. A content model must be formed such that during validation of an element information item sequence, the particle contained directly, indirectly or implicitly therein with which to attempt to validate each item in the sequence in turn can be uniquely determined without examining the content or attributes of that item, and without any information about the items in the remainder of the sequence.|XmlPortImport:XmlSchema ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_fo_dflt_f1_other()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62929, '<Items xmlns:p="urn:xp"><Item><Code xmlns="urn:other">Q1</Code><p:Name>n</p:Name></Item></Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' has invalid child element ''Code'' in namespace ''urn:other''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_fol_dflt_f1_other()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62935, '<Items xmlns:p="urn:xp"><Item><Code xmlns="urn:other">Q1</Code><p:Name>n</p:Name></Item></Items>', 0));
        Observer.Expect('import', 'error:Wildcard ''##other'' allows element ''urn:xp:Code'', and causes the content model to become ambiguous. A content model must be formed such that during validation of an element information item sequence, the particle contained directly, indirectly or implicitly therein with which to attempt to validate each item in the sequence in turn can be uniquely determined without examining the content or attributes of that item, and without any information about the items in the remainder of the sequence.|XmlPortImport:XmlSchema ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_fo_dflt_row_other()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62929, '<Items xmlns:p="urn:xp"><Item xmlns="urn:other"><Code>Q1</Code><Name>n</Name></Item></Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' has invalid child element ''Item'' in namespace ''urn:other''. List of possible elements expected: ''Item''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_fol_dflt_row_other()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62935, '<Items xmlns:p="urn:xp"><Item xmlns="urn:other"><Code>Q1</Code><Name>n</Name></Item></Items>', 0));
        Observer.Expect('import', 'error:Wildcard ''##other'' allows element ''urn:xp:Code'', and causes the content model to become ambiguous. A content model must be formed such that during validation of an element information item sequence, the particle contained directly, indirectly or implicitly therein with which to attempt to validate each item in the sequence in turn can be uniquely determined without examining the content or attributes of that item, and without any information about the items in the remainder of the sequence.|XmlPortImport:XmlSchema ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_fo_f1_other_same_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62929, '<Items xmlns:p="urn:xp"><Item><p:Code xmlns:p="urn:other">Q1</p:Code><p:Name>n</p:Name></Item><Item><p:Code>Q2</p:Code><p:Name>m</p:Name></Item></Items>', 0));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' has invalid child element ''Code'' in namespace ''urn:other''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_fol_f1_other_same_r2()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62935, '<Items xmlns:p="urn:xp"><Item><p:Code xmlns:p="urn:other">Q1</p:Code><p:Name>n</p:Name></Item><Item><p:Code>Q2</p:Code><p:Name>m</p:Name></Item></Items>', 0));
        Observer.Expect('import', 'error:Wildcard ''##other'' allows element ''urn:xp:Code'', and causes the content model to become ambiguous. A content model must be formed such that during validation of an element information item sequence, the particle contained directly, indirectly or implicitly therein with which to attempt to validate each item in the sequence in turn can be uniquely determined without examining the content or attributes of that item, and without any information about the items in the remainder of the sequence.|XmlPortImport:XmlSchema ## rows=S0=s:0:0; ## trace=');
        Observer.Verify();
    end;

    [Test]
    procedure H2_brk1_B_r2_ctl()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62936, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name></p:Item></p:Items>', 1));
        Observer.Expect('import', 'ok ## rows=S0=s:0:0; ## trace=init 1,');
        Observer.Verify();
    end;

    [Test]
    procedure H2_brk1_B_r2_fz()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62936, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name></p:Item><p:Item><p:Code>R2</p:Code><Name xmlns="urn:z">n2</Name></p:Item></p:Items>', 1));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Name'' in namespace ''urn:z''. List of possible elements expected: ''Name'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=init 1,');
        Observer.Verify();
    end;

    [Test]
    procedure H2_brk1_B_r2_fzp()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62936, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name></p:Item><p:Item><p:Code>R2</p:Code><z:Name xmlns:z="urn:z">n2</z:Name></p:Item></p:Items>', 1));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Name'' in namespace ''urn:z''. List of possible elements expected: ''Name'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=init 1,');
        Observer.Verify();
    end;

    [Test]
    procedure H2_brk1_B_r2_order()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62936, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name></p:Item><p:Item><p:Name>n2</p:Name><p:Code>R2</p:Code></p:Item></p:Items>', 1));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Name'' in namespace ''urn:xp''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=init 1,');
        Observer.Verify();
    end;

    [Test]
    procedure H2_brk1_B_r2_tpz()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62936, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name></p:Item><Item xmlns="urn:z"><Code>R2</Code><Name>n2</Name></Item></p:Items>', 1));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:z''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=init 1,');
        Observer.Verify();
    end;

    [Test]
    procedure H2_brk1_B_r2_tpx()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62936, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name></p:Item><Item xmlns="urn:xp"><Code>R2</Code><Name>n2</Name></Item></p:Items>', 1));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=init 1,');
        Observer.Verify();
    end;

    [Test]
    procedure H2_brk1_B_bogus_root()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62936, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name></p:Item><p:Bogus/></p:Items>', 1));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Bogus'' in namespace ''urn:xp''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=init 1,');
        Observer.Verify();
    end;

    [Test]
    procedure H2_brk1_B_bogus_row()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62936, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name></p:Item><p:Item><p:Code>R2</p:Code><p:Bogus/></p:Item></p:Items>', 1));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Bogus'' in namespace ''urn:xp''. List of possible elements expected: ''Name'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=init 1,');
        Observer.Verify();
    end;

    [Test]
    procedure H2_brk1_L_r2_ctl()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62937, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>', 1));
        Observer.Expect('import', 'ok ## rows=S0=s:0:0; ## trace=init 1,');
        Observer.Verify();
    end;

    [Test]
    procedure H2_brk1_L_r2_fz()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62937, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><Name xmlns="urn:z">n2</Name><p:Qty>2</p:Qty></p:Item></p:Items>', 1));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Qty'' in namespace ''urn:xp''. List of possible elements expected: ''Name'' in namespace ''urn:xp'' as well as any element in namespace ''##other''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=init 1,');
        Observer.Verify();
    end;

    [Test]
    procedure H2_brk1_L_r2_fzp()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62937, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><z:Name xmlns:z="urn:z">n2</z:Name><p:Qty>2</p:Qty></p:Item></p:Items>', 1));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Qty'' in namespace ''urn:xp''. List of possible elements expected: ''Name'' in namespace ''urn:xp'' as well as any element in namespace ''##other''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=init 1,');
        Observer.Verify();
    end;

    [Test]
    procedure H2_brk1_L_r2_order()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62937, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Name>n2</p:Name><p:Code>R2</p:Code><p:Qty>2</p:Qty></p:Item></p:Items>', 1));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Name'' in namespace ''urn:xp''. List of possible elements expected: ''Code'' in namespace ''urn:xp'' as well as any element in namespace ''##other''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=init 1,');
        Observer.Verify();
    end;

    [Test]
    procedure H2_brk1_L_r2_tpz()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62937, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:z"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item></p:Items>', 1));
        Observer.Expect('import', 'ok ## rows=S0=s:0:0; ## trace=init 1,');
        Observer.Verify();
    end;

    [Test]
    procedure H2_brk1_L_r2_tpx()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62937, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item></p:Items>', 1));
        Observer.Expect('import', 'ok ## rows=S0=s:0:0; ## trace=init 1,');
        Observer.Verify();
    end;

    [Test]
    procedure H2_brk1_L_bogus_root()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62937, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Bogus/></p:Items>', 1));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Bogus'' in namespace ''urn:xp''. List of possible elements expected: ''Item'' in namespace ''urn:xp'' as well as any element in namespace ''##other''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=init 1,');
        Observer.Verify();
    end;

    [Test]
    procedure H2_brk1_L_bogus_row()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62937, '<p:Items xmlns:p="urn:xp" xmlns:q="urn:xq"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Bogus/></p:Item></p:Items>', 1));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Bogus'' in namespace ''urn:xp''. List of possible elements expected: ''Name'' in namespace ''urn:xp'' as well as any element in namespace ''##other''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=init 1,');
        Observer.Verify();
    end;

    [Test]
    procedure H2_brk1_O_r2_ctl()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62938, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Name>n2</p:Name><p:Qty>2</p:Qty></p:Item></p:Items>', 1));
        Observer.Expect('import', 'ok ## rows=S0=s:0:0; ## trace=init 1,');
        Observer.Verify();
    end;

    [Test]
    procedure H2_brk1_O_r2_fz()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62938, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><Name xmlns="urn:z">n2</Name><p:Qty>2</p:Qty></p:Item></p:Items>', 1));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Name'' in namespace ''urn:z''. List of possible elements expected: ''Name'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=init 1,');
        Observer.Verify();
    end;

    [Test]
    procedure H2_brk1_O_r2_fzp()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62938, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><z:Name xmlns:z="urn:z">n2</z:Name><p:Qty>2</p:Qty></p:Item></p:Items>', 1));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Name'' in namespace ''urn:z''. List of possible elements expected: ''Name'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=init 1,');
        Observer.Verify();
    end;

    [Test]
    procedure H2_brk1_O_r2_order()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62938, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Name>n2</p:Name><p:Code>R2</p:Code><p:Qty>2</p:Qty></p:Item></p:Items>', 1));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Name'' in namespace ''urn:xp''. List of possible elements expected: ''Code'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=init 1,');
        Observer.Verify();
    end;

    [Test]
    procedure H2_brk1_O_r2_tpz()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62938, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:z"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item></p:Items>', 1));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Item'' in namespace ''urn:z''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=init 1,');
        Observer.Verify();
    end;

    [Test]
    procedure H2_brk1_O_r2_tpx()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62938, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><Item xmlns="urn:xp"><Code>R2</Code><Name>n2</Name><Qty>2</Qty></Item></p:Items>', 1));
        Observer.Expect('import', 'error:The Element <Item> is unexpected.|XmlPortUnexpectedElement ## rows=S0=s:0:0; ## trace=init 1,');
        Observer.Verify();
    end;

    [Test]
    procedure H2_brk1_O_bogus_root()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62938, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Bogus/></p:Items>', 1));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Items'' in namespace ''urn:xp'' has invalid child element ''Bogus'' in namespace ''urn:xp''. List of possible elements expected: ''Item'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=init 1,');
        Observer.Verify();
    end;

    [Test]
    procedure H2_brk1_O_bogus_row()
    var
        Observer: Codeunit "Probe Observer";
        H: Codeunit "LT XpM Helper";
    begin
        Observer.Observe('import', H.ImportB(62938, '<p:Items xmlns:p="urn:xp"><p:Item><p:Code>R1</p:Code><p:Name>n1</p:Name><p:Qty>1</p:Qty></p:Item><p:Item><p:Code>R2</p:Code><p:Bogus/></p:Item></p:Items>', 1));
        Observer.Expect('import', 'error:Imported XML cannot validate with the schema: The element ''Item'' in namespace ''urn:xp'' has invalid child element ''Bogus'' in namespace ''urn:xp''. List of possible elements expected: ''Name'' in namespace ''urn:xp''.|XmlPortInvalidXml ## rows=S0=s:0:0; ## trace=init 1,');
        Observer.Verify();
    end;
}
