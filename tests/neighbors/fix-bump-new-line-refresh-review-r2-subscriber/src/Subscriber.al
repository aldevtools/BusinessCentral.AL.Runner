// The part SetValue after the failed step (StaleUpdateNewLineFacts.al:1111) on a page whose validate events have a subscriber:
// the gate of failed_step_part_set_value reads the subscriber, so this page keeps main's path.
table 73680 "NL SB Line"
{
    fields
    {
        field(1; "Batch Name"; Code[10]) { }
        field(2; "Line No."; Integer) { }
        field(3; "No."; Code[20])
        {
            trigger OnValidate()
            begin
                Log.Add('L.No:' + "No.");
            end;
        }
    }
    keys
    {
        key(PK; "Batch Name", "Line No.") { Clustered = true; }
    }

    var
        Log: Codeunit "NL SB Log";
}

page 73681 "NL SB Part"
{
    PageType = ListPart;
    SourceTable = "NL SB Line";
    DelayedInsert = true;
    AutoSplitKey = true;

    layout
    {
        area(Content)
        {
            field(Boom; Boom)
            {
                ApplicationArea = All;
                trigger OnValidate()
                begin
                    Error('NL SB boom');
                end;
            }
            repeater(Lines)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange("Batch Name", 'B3');
        Rec.FilterGroup(0);
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Rec."Batch Name" := 'B3';
    end;

    var
        Boom: Integer;
}

page 73682 "NL SB Host"
{
    PageType = Card;
    layout
    {
        area(Content)
        {
            part(Lines; "NL SB Part") { ApplicationArea = All; }
        }
    }
}

codeunit 73683 "NL SB Log"
{
    SingleInstance = true;

    var
        Entries: Text;

    procedure Add(Entry: Text)
    begin
        if Entries <> '' then
            Entries += ';';
        Entries += Entry;
    end;

    procedure Take() Result: Text
    begin
        Result := Entries;
        Entries := '';
    end;
}

codeunit 73684 "NL SB Subscriber"
{
    [EventSubscriber(ObjectType::Page, Page::"NL SB Part", 'OnBeforeValidateEvent', 'Line No.', false, false)]
    local procedure OnBeforeValidateLineNo(var Rec: Record "NL SB Line")
    begin
        Log.Add('S.LineNo');
    end;

    var
        Log: Codeunit "NL SB Log";
}

codeunit 73685 "NL SB Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NL SB Log";

    // SetValue of "No." after the failed Boom on a part whose page has a validate event subscriber (on another control).
    [Test]
    procedure Part_SetValueWithSubscriber()
    var
        Line: Record "NL SB Line";
        P: TestPage "NL SB Host";
    begin
        Line.DeleteAll();
        P.OpenEdit();
        asserterror P.Lines.Boom.SetValue(1);
        Log.Take();
        asserterror P.Lines."No.".SetValue('X');
        if GetLastErrorText() <> 'The row does not exist on the TestPage.' then
            Error('step: %1', GetLastErrorText());
    end;

    // The control: the failed Boom itself, the same on both binaries.
    [Test]
    procedure Part_BoomFails()
    var
        Line: Record "NL SB Line";
        P: TestPage "NL SB Host";
    begin
        Line.DeleteAll();
        P.OpenEdit();
        asserterror P.Lines.Boom.SetValue(1);
        if GetLastErrorText() <> 'Validation error for Field: Boom,  Message = ''NL SB boom''' then
            Error('boom: %1', GetLastErrorText());
    end;
}
