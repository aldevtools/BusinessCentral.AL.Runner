// Neighbors of al-vm `own_area_bindings_pinned` (the bindings of the own-area caption pins, CaptionClassOwnArea.al): the live
// manual bindings are none or exactly the ones the test session's login left; any other binding on the literal Card is served
// under `own-area-caption-bound-subscriber` (corpus PR 1942). The binder has the shape of Base
// Application's "API - Upd. Ref. Fields Binder": a SingleInstance codeunit that binds a manual subscriber held in its global
// at login. One table and page per test (BC resolves a class text once per session). The pages, tables and resolver are those of CaptionClassOwnArea.al:25-93, :144-156, :210-224.
codeunit 52900 "NLB Own Log"
{
    SingleInstance = true;

    var
        Calls: Text;

    procedure Take(): Text
    var
        Result: Text;
    begin
        Result := Calls;
        Calls := '';
        if Result = '' then
            exit('none');
        exit(Result);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Caption Class", 'OnResolveCaptionClass', '', true, true)]
    local procedure OnResolve(CaptionArea: Text; CaptionExpr: Text; Language: Integer; var Caption: Text; var Resolved: Boolean)
    var
        AreaKey: Text;
        LanguageText: Text;
    begin
        AreaKey := CaptionArea.Trim().ToUpper();
        if not (AreaKey.StartsWith('CCAO') or CaptionExpr.Contains('ccao')) then
            exit;
        if Language = GlobalLanguage() then
            LanguageText := 's'
        else
            LanguageText := Format(Language);
        Calls += '(' + CaptionArea + '|' + CaptionExpr + '|' + LanguageText + ')';
        if AreaKey.StartsWith('CCAOC') then begin
            Caption := 'R[' + CaptionExpr + ']';
            Resolved := true;
        end;
    end;
}

table 52920 "NLB Literal Row A"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; "Dimension 1"; Decimal) { CaptionClass = 'CCAOCLA,2,1'; }
        field(3; "Not Shown"; Decimal) { CaptionClass = 'CCAOCMA,2,1'; }
    }

    keys { key(PK; Id) { Clustered = true; } }
}

table 52921 "NLB Literal Row B"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; "Dimension 1"; Decimal) { CaptionClass = 'CCAOCLB,2,1'; }
        field(3; "Not Shown"; Decimal) { CaptionClass = 'CCAOCMB,2,1'; }
    }

    keys { key(PK; Id) { Clustered = true; } }
}

table 52922 "NLB Literal Row C"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; "Dimension 1"; Decimal) { CaptionClass = 'CCAOCLC,2,1'; }
        field(3; "Not Shown"; Decimal) { CaptionClass = 'CCAOCMC,2,1'; }
    }

    keys { key(PK; Id) { Clustered = true; } }
}

table 52923 "NLB Literal Row D"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; "Dimension 1"; Decimal) { CaptionClass = 'CCAOCLD,2,1'; }
        field(3; "Not Shown"; Decimal) { CaptionClass = 'CCAOCMD,2,1'; }
    }

    keys { key(PK; Id) { Clustered = true; } }
}

table 52901 "NLB Watched"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
    }

    keys { key(PK; Id) { Clustered = true; } }
}

page 52920 "NLB Literal Card A"
{
    PageType = Card;
    SourceTable = "NLB Literal Row A";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
            field("Dimension 1"; Rec."Dimension 1") { ApplicationArea = All; }
        }
    }
}

page 52921 "NLB Literal Card B"
{
    PageType = Card;
    SourceTable = "NLB Literal Row B";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
            field("Dimension 1"; Rec."Dimension 1") { ApplicationArea = All; }
        }
    }
}

page 52922 "NLB Literal Card C"
{
    PageType = Card;
    SourceTable = "NLB Literal Row C";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
            field("Dimension 1"; Rec."Dimension 1") { ApplicationArea = All; }
        }
    }
}

page 52923 "NLB Literal Card D"
{
    PageType = Card;
    SourceTable = "NLB Literal Row D";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
            field("Dimension 1"; Rec."Dimension 1") { ApplicationArea = All; }
        }
    }
}

table 52924 "NLB Literal Row E"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; "Dimension 1"; Decimal) { CaptionClass = 'CCAOCLE,2,1'; }
        field(3; "Not Shown"; Decimal) { CaptionClass = 'CCAOCME,2,1'; }
    }
}

page 52924 "NLB Literal Card E"
{
    PageType = Card;
    SourceTable = "NLB Literal Row E";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
            field("Dimension 1"; Rec."Dimension 1") { ApplicationArea = All; }
        }
    }
}

// The manual subscriber the login binds: it subscribes to a table event only, as "API - Update Referenced Fields" does.
codeunit 52901 "NLB Held Subscriber"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Table, Database::"NLB Watched", 'OnBeforeInsertEvent', '', false, false)]
    local procedure OnBeforeInsertWatched(var Rec: Record "NLB Watched"; RunTrigger: Boolean)
    begin
    end;
}

codeunit 52902 "NLB Login Binder"
{
    SingleInstance = true;

    var
        Held: Codeunit "NLB Held Subscriber";

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure BindAtLogin()
    begin
        if BindSubscription(Held) then;
    end;

    procedure UnbindHeld()
    begin
        if UnbindSubscription(Held) then;
    end;

    procedure UnbindAndClearHeld()
    begin
        if UnbindSubscription(Held) then;
        Clear(Held);
    end;
}

// A manual subscriber a test binds itself.
codeunit 52903 "NLB Own Subscriber"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Table, Database::"NLB Watched", 'OnBeforeInsertEvent', '', false, false)]
    local procedure OnBeforeInsertWatched(var Rec: Record "NLB Watched"; RunTrigger: Boolean)
    begin
    end;
}
