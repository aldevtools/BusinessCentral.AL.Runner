// Where the moves and searches of a TestPage lead after a line typed out of key order, or with blank lines: rows 10 (A),
// 20 (B) and 30 (C), a line 35 (X) typed below 10. The page lists 10, 35, 20, 30. Each expected text is BC 28.5's own answer.
table 50104 "ASN Lm Row"
{
    fields
    {
        field(1; "Head Code"; Code[10]) { }
        field(2; "Line No."; Integer) { }
        field(3; Tag; Code[10]) { }
    }
    keys { key(PK; "Head Code", "Line No.") { Clustered = true; } }
}
table 50105 "ASN Lm Head"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Code; Code[10]) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}
page 50113 "ASN Lm List"
{
    PageType = List;
    SourceTable = "ASN Lm Row";
    AutoSplitKey = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field("Line No."; Rec."Line No.") { }
                field(Tag; Rec.Tag) { }
            }
        }
    }
}
page 50114 "ASN Lm Part"
{
    PageType = ListPart;
    SourceTable = "ASN Lm Row";
    AutoSplitKey = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field("Line No."; Rec."Line No.") { }
                field(Tag; Rec.Tag) { }
            }
        }
    }
}
page 50117 "ASN Lm Card"
{
    PageType = Card;
    SourceTable = "ASN Lm Head";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { }
            part(Lines; "ASN Lm Part") { SubPageLink = "Head Code" = field(Code); }
        }
    }
}
codeunit 50112 "ASN Listed Moves"
{
    Subtype = Test;

    // First in the codeunit: main refuses other cells, and would flag every test after one (ran-after-refused-step).
    [Test]
    procedure List_Blank2_Last()
    begin
        CheckList('new new page:Last',
            'found=No at=30/C then rows 10A 20B 30C 10030N ');
    end;

    [Test]
    procedure List_Blank_Last()
    begin
        CheckList('new page:Last',
            'found=No at=30/C then rows 10A 20B 30C 10030N ');
    end;

    [Test]
    procedure List_Dirty_Next()
    begin
        CheckList('type page:Next',
            'found=No at=20/B then rows 10A 20B 25N 30C 35X ');
    end;

    [Test]
    procedure List_Dirty_SetCurrentKey()
    begin
        CheckList('type sck',
            'found=No at=10/A then rows 10A 15N 20B 30C 35X ');
    end;

    [Test]
    procedure List_Saved_SetCurrentKey()
    begin
        CheckList('type key:20 sck',
            'found=No at=10/A then rows 10A 15N 20B 30C 35X ');
    end;

    [Test]
    procedure Part_Blank2_Last()
    begin
        CheckPart('new new page:Last',
            'found=No at=30/C then rows 10A 20B 30C 10030N ');
    end;

    [Test]
    procedure Part_Blank_Last()
    begin
        CheckPart('new page:Last',
            'found=No at=30/C then rows 10A 20B 30C 10030N ');
    end;

    [Test]
    procedure Part_Ctl_GoToKey20()
    begin
        CheckPart('type key:20 key:20',
            'found=No at=20/B then rows 10A 20B 25N 30C 35X ');
    end;

    [Test]
    procedure Part_Dirty_Next()
    begin
        CheckPart('type page:Next',
            'found=No at=20/B then rows 10A 20B 25N 30C 35X ');
    end;

    [Test]
    procedure Part_Dirty_SetCurrentKey()
    begin
        CheckPart('type sck',
            'found=No at=10/A then rows 10A 15N 20B 30C 35X ');
    end;

    [Test]
    procedure Part_Saved_SetCurrentKey()
    begin
        CheckPart('type key:20 sck',
            'found=No at=10/A then rows 10A 15N 20B 30C 35X ');
    end;

    [Test]
    procedure List_Saved_FF_from20_X()
    begin
        CheckList('type key:20 find:FindFirstField:X',
            'found=Yes at=35/X then The line cannot be split.');
    end;

    [Test]
    procedure List_Saved_FF_from20_A()
    begin
        CheckList('type key:20 find:FindFirstField:A',
            'found=Yes at=10/A then rows 10A 20B 22N 30C 35X ');
    end;

    [Test]
    procedure List_Saved_FF_from20_C()
    begin
        CheckList('type key:20 find:FindFirstField:C',
            'found=Yes at=30/C then rows 10A 20B 30C 35X 10030N ');
    end;

    [Test]
    procedure List_Saved_FF_from20_Z()
    begin
        CheckList('type key:20 find:FindFirstField:Z',
            'found=No at=20/B then rows 10A 20B 25N 30C 35X ');
    end;

    [Test]
    procedure List_Saved_FN_from10_X()
    begin
        CheckList('type key:10 find:FindNextField:X',
            'found=Yes at=35/X then The line cannot be split.');
    end;

    [Test]
    procedure List_Saved_FN_from20_X()
    begin
        CheckList('type key:20 find:FindNextField:X',
            'found=No at=20/B then rows 10A 20B 25N 30C 35X ');
    end;

    [Test]
    procedure List_Saved_FN_from20_C()
    begin
        CheckList('type key:20 find:FindNextField:C',
            'found=Yes at=30/C then rows 10A 20B 30C 35X 10030N ');
    end;

    [Test]
    procedure List_Saved_FN_from10_C()
    begin
        CheckList('type key:10 find:FindNextField:C',
            'found=Yes at=30/C then rows 10A 20B 30C 35X 10030N ');
    end;

    [Test]
    procedure List_Saved_FN_from20_Z()
    begin
        CheckList('type key:20 find:FindNextField:Z',
            'found=No at=20/B then rows 10A 20B 25N 30C 35X ');
    end;

    [Test]
    procedure List_Saved_FP_from30_X()
    begin
        CheckList('type key:30 find:FindPreviousField:X',
            'found=Yes at=35/X then The line cannot be split.');
    end;

    [Test]
    procedure List_Saved_FP_from20_X()
    begin
        CheckList('type key:20 find:FindPreviousField:X',
            'found=Yes at=35/X then The line cannot be split.');
    end;

    [Test]
    procedure List_Saved_FP_from20_A()
    begin
        CheckList('type key:20 find:FindPreviousField:A',
            'found=Yes at=10/A then rows 10A 20B 22N 30C 35X ');
    end;

    [Test]
    procedure List_Saved_FP_from30_A()
    begin
        CheckList('type key:30 find:FindPreviousField:A',
            'found=Yes at=10/A then rows 10A 20B 22N 30C 35X ');
    end;

    [Test]
    procedure List_Saved_FP_from20_Z()
    begin
        CheckList('type key:20 find:FindPreviousField:Z',
            'found=No at=20/B then rows 10A 20B 25N 30C 35X ');
    end;

    [Test]
    procedure List_Saved_FF_from20_ZUnused()
    begin
        CheckList('type key:20 commit miss:FindFirstField',
            'found=No at=The row does not exist on the TestPage. | 20/B then rows 10A 20B 25N 30C 35X ');
    end;

    [Test]
    procedure List_Saved_FN_from20_ZUnused()
    begin
        CheckList('type key:20 commit miss:FindNextField',
            'found=No at=The row does not exist on the TestPage. | 20/B then rows 10A 20B 25N 30C 35X ');
    end;

    [Test]
    procedure List_Saved_FP_from20_ZUnused()
    begin
        CheckList('type key:20 commit miss:FindPreviousField',
            'found=No at=The row does not exist on the TestPage. | 20/B then rows 10A 20B 25N 30C 35X ');
    end;

    [Test]
    procedure List_Ctl_GoToKey10()
    begin
        CheckList('type key:20 key:10',
            'found=No at=10/A then rows 10A 20B 22N 30C 35X ');
    end;

    [Test]
    procedure List_Ctl_GoToKey20()
    begin
        CheckList('type key:20 key:20',
            'found=No at=20/B then rows 10A 20B 25N 30C 35X ');
    end;

    [Test]
    procedure List_Ctl_GoToKey30()
    begin
        CheckList('type key:20 key:30',
            'found=No at=30/C then rows 10A 20B 30C 35X 10030N ');
    end;

    [Test]
    procedure List_Ctl_GoToKey35()
    begin
        CheckList('type key:20 key:35',
            'found=No at=35/X then The line cannot be split.');
    end;

    [Test]
    procedure List_Ctl_First()
    begin
        CheckList('type key:20 page:First',
            'found=No at=10/A then rows 10A 20B 22N 30C 35X ');
    end;

    [Test]
    procedure List_Dirty_FF_X()
    begin
        CheckList('type find:FindFirstField:X',
            'found=Yes at=35/X then The line cannot be split.');
    end;

    [Test]
    procedure List_Dirty_FF_A()
    begin
        CheckList('type find:FindFirstField:A',
            'found=Yes at=10/A then rows 10A 20B 22N 30C 35X ');
    end;

    [Test]
    procedure List_Dirty_FF_Z()
    begin
        CheckList('type find:FindFirstField:Z',
            'found=No at=35/X then The line cannot be split.');
    end;

    [Test]
    procedure List_Dirty_FN_X()
    begin
        CheckList('type find:FindNextField:X',
            'found=No at=35/X then The line cannot be split.');
    end;

    [Test]
    procedure List_Dirty_FN_C()
    begin
        CheckList('type find:FindNextField:C',
            'found=Yes at=30/C then rows 10A 20B 30C 35X 10030N ');
    end;

    [Test]
    procedure List_Dirty_FN_Z()
    begin
        CheckList('type find:FindNextField:Z',
            'found=No at=35/X then The line cannot be split.');
    end;

    [Test]
    procedure List_Dirty_FP_X()
    begin
        CheckList('type find:FindPreviousField:X',
            'found=No at=35/X then The line cannot be split.');
    end;

    [Test]
    procedure List_Dirty_FP_A()
    begin
        CheckList('type find:FindPreviousField:A',
            'found=Yes at=10/A then rows 10A 20B 22N 30C 35X ');
    end;

    [Test]
    procedure List_Dirty_FP_Z()
    begin
        CheckList('type find:FindPreviousField:Z',
            'found=No at=35/X then The line cannot be split.');
    end;

    [Test]
    procedure List_Blank_FP_A()
    begin
        CheckList('new find:FindPreviousField:A',
            'found=Yes at=10/A then rows 10A 13N 20B 30C ');
    end;

    [Test]
    procedure List_Blank2_FP_A()
    begin
        CheckList('new new find:FindPreviousField:A',
            'found=Yes at=10/A then rows 10A 12N 20B 30C ');
    end;

    [Test]
    procedure List_Blank_FF_A()
    begin
        CheckList('new find:FindFirstField:A',
            'found=Yes at=10/A then rows 10A 13N 20B 30C ');
    end;

    [Test]
    procedure List_Blank2_FF_C()
    begin
        CheckList('new new find:FindFirstField:C',
            'found=No at=0/ then rows 10A 16N 20B 30C ');
    end;

    [Test]
    procedure List_Blank_FN_B()
    begin
        CheckList('new find:FindNextField:B',
            'found=No at=0/ then rows 10A 16N 20B 30C ');
    end;

    [Test]
    procedure List_Blank_Previous_FN_B()
    begin
        CheckList('new page:Previous find:FindNextField:B',
            'found=No at=10/A then rows 10A 13N 20B 30C ');
    end;

    [Test]
    procedure List_Blank2_FP_B()
    begin
        CheckList('new new find:FindPreviousField:B',
            'found=No at=0/ then rows 10A 16N 20B 30C ');
    end;

    [Test]
    procedure List_Blank_FF_Z()
    begin
        CheckList('new find:FindFirstField:Z',
            'found=No at=0/ then rows 10A 16N 20B 30C ');
    end;

    [Test]
    procedure List_Blank_FN_Z()
    begin
        CheckList('new find:FindNextField:Z',
            'found=No at=0/ then rows 10A 16N 20B 30C ');
    end;

    [Test]
    procedure List_Blank_FP_Z()
    begin
        CheckList('new find:FindPreviousField:Z',
            'found=No at=0/ then rows 10A 16N 20B 30C ');
    end;

    [Test]
    procedure List_Blank_Previous_FN_Z()
    begin
        CheckList('new page:Previous find:FindNextField:Z',
            'found=No at=10/A then rows 10A 13N 20B 30C ');
    end;

    [Test]
    procedure List_Saved_Next()
    begin
        CheckList('type key:20 page:Next',
            'found=No at=30/C then rows 10A 20B 30C 35X 10030N ');
    end;

    [Test]
    procedure List_Saved_Previous()
    begin
        CheckList('type key:20 page:Previous',
            'found=No at=35/X then The line cannot be split.');
    end;

    [Test]
    procedure List_Saved_Last()
    begin
        CheckList('type key:20 page:Last',
            'found=No at=30/C then rows 10A 20B 30C 35X 10030N ');
    end;

    [Test]
    procedure List_Saved_NextNext()
    begin
        CheckList('type key:20 page:Next page:Next',
            'found=No at=0/ then rows 10A 20B 30C 35X 20030N ');
    end;

    [Test]
    procedure List_Saved_PreviousPrevious()
    begin
        CheckList('type key:20 page:Previous page:Previous',
            'found=No at=10/A then rows 10A 20B 22N 30C 35X ');
    end;

    [Test]
    procedure List_Saved_FirstNext()
    begin
        CheckList('type key:20 page:First page:Next',
            'found=No at=35/X then The line cannot be split.');
    end;

    [Test]
    procedure List_Saved_FirstNextNext()
    begin
        CheckList('type key:20 page:First page:Next page:Next',
            'found=No at=20/B then rows 10A 20B 25N 30C 35X ');
    end;

    [Test]
    procedure List_Saved_FirstNextNextNext()
    begin
        CheckList('type key:20 page:First page:Next page:Next page:Next',
            'found=No at=30/C then rows 10A 20B 30C 35X 10030N ');
    end;

    [Test]
    procedure List_Saved_LastPrevious()
    begin
        CheckList('type key:20 page:Last page:Previous',
            'found=No at=20/B then rows 10A 20B 25N 30C 35X ');
    end;

    [Test]
    procedure List_Saved_LastNext()
    begin
        CheckList('type key:20 page:Last page:Next',
            'found=No at=0/ then rows 10A 20B 30C 35X 20030N ');
    end;

    [Test]
    procedure List_Dirty_First()
    begin
        CheckList('type page:First',
            'found=No at=10/A then rows 10A 20B 22N 30C 35X ');
    end;

    [Test]
    procedure List_Dirty_Last()
    begin
        CheckList('type page:Last',
            'found=No at=30/C then rows 10A 20B 30C 35X 10030N ');
    end;

    [Test]
    procedure List_Dirty_Previous()
    begin
        CheckList('type page:Previous',
            'found=No at=10/A then rows 10A 20B 22N 30C 35X ');
    end;

    [Test]
    procedure List_Blank_First()
    begin
        CheckList('new page:First',
            'found=No at=10/A then rows 10A 13N 20B 30C ');
    end;

    [Test]
    procedure List_Blank2_First()
    begin
        CheckList('new new page:First',
            'found=No at=10/A then rows 10A 12N 20B 30C ');
    end;

    [Test]
    procedure List_Blank_NextNext()
    begin
        CheckList('new page:Previous page:Next page:Next',
            'found=No at=0/ then rows 10A 16N 20B 30C ');
    end;

    [Test]
    procedure List_Blank_First_Next_Next()
    begin
        CheckList('new page:First page:Next page:Next',
            'found=No at=0/ then rows 10A 16N 20B 30C ');
    end;

    [Test]
    procedure List_BlankAbove_FP_A()
    begin
        CheckList('new key:20 find:FindPreviousField:A',
            'The row does not exist on the TestPage.');
    end;

    [Test]
    procedure List_BlankAbove_FP_Z()
    begin
        CheckList('new key:20 find:FindPreviousField:Z',
            'The row does not exist on the TestPage.');
    end;

    [Test]
    procedure List_BlankAbove_FF_B()
    begin
        CheckList('new key:20 find:FindFirstField:B',
            'The row does not exist on the TestPage.');
    end;

    [Test]
    procedure List_BlankAbove_FN_C()
    begin
        CheckList('new key:20 find:FindNextField:C',
            'The row does not exist on the TestPage.');
    end;

    [Test]
    procedure List_BlankBelow_FN_B()
    begin
        CheckList('new key:10 find:FindNextField:B',
            'found=No at=10/A then rows 10A 13N 20B 30C ');
    end;

    [Test]
    procedure Part_Saved_FF_from20_X()
    begin
        CheckPart('type key:20 find:FindFirstField:X',
            'found=Yes at=35/X then The line cannot be split.');
    end;

    [Test]
    procedure Part_Saved_FF_from20_A()
    begin
        CheckPart('type key:20 find:FindFirstField:A',
            'found=Yes at=10/A then rows 10A 20B 22N 30C 35X ');
    end;

    [Test]
    procedure Part_Saved_FF_from20_C()
    begin
        CheckPart('type key:20 find:FindFirstField:C',
            'found=Yes at=30/C then rows 10A 20B 30C 35X 10030N ');
    end;

    [Test]
    procedure Part_Saved_FF_from20_Z()
    begin
        CheckPart('type key:20 find:FindFirstField:Z',
            'found=No at=20/B then rows 10A 20B 25N 30C 35X ');
    end;

    [Test]
    procedure Part_Saved_FN_from10_X()
    begin
        CheckPart('type key:10 find:FindNextField:X',
            'found=Yes at=35/X then The line cannot be split.');
    end;

    [Test]
    procedure Part_Saved_FN_from20_X()
    begin
        CheckPart('type key:20 find:FindNextField:X',
            'found=No at=20/B then rows 10A 20B 25N 30C 35X ');
    end;

    [Test]
    procedure Part_Saved_FN_from20_C()
    begin
        CheckPart('type key:20 find:FindNextField:C',
            'found=Yes at=30/C then rows 10A 20B 30C 35X 10030N ');
    end;

    [Test]
    procedure Part_Saved_FN_from10_C()
    begin
        CheckPart('type key:10 find:FindNextField:C',
            'found=Yes at=30/C then rows 10A 20B 30C 35X 10030N ');
    end;

    [Test]
    procedure Part_Saved_FN_from20_Z()
    begin
        CheckPart('type key:20 find:FindNextField:Z',
            'found=No at=20/B then rows 10A 20B 25N 30C 35X ');
    end;

    [Test]
    procedure Part_Saved_FP_from30_X()
    begin
        CheckPart('type key:30 find:FindPreviousField:X',
            'found=Yes at=35/X then The line cannot be split.');
    end;

    [Test]
    procedure Part_Saved_FP_from20_X()
    begin
        CheckPart('type key:20 find:FindPreviousField:X',
            'found=Yes at=35/X then The line cannot be split.');
    end;

    [Test]
    procedure Part_Saved_FP_from20_A()
    begin
        CheckPart('type key:20 find:FindPreviousField:A',
            'found=Yes at=10/A then rows 10A 20B 22N 30C 35X ');
    end;

    [Test]
    procedure Part_Saved_FP_from30_A()
    begin
        CheckPart('type key:30 find:FindPreviousField:A',
            'found=Yes at=10/A then rows 10A 20B 22N 30C 35X ');
    end;

    [Test]
    procedure Part_Saved_FP_from20_Z()
    begin
        CheckPart('type key:20 find:FindPreviousField:Z',
            'found=No at=20/B then rows 10A 20B 25N 30C 35X ');
    end;

    [Test]
    procedure Part_Saved_FF_from20_ZUnused()
    begin
        CheckPart('type key:20 commit miss:FindFirstField',
            'found=No at=The row does not exist on the TestPage. | 20/B then rows 10A 20B 25N 30C 35X ');
    end;

    [Test]
    procedure Part_Saved_FN_from20_ZUnused()
    begin
        CheckPart('type key:20 commit miss:FindNextField',
            'found=No at=The row does not exist on the TestPage. | 20/B then rows 10A 20B 25N 30C 35X ');
    end;

    [Test]
    procedure Part_Saved_FP_from20_ZUnused()
    begin
        CheckPart('type key:20 commit miss:FindPreviousField',
            'found=No at=The row does not exist on the TestPage. | 20/B then rows 10A 20B 25N 30C 35X ');
    end;

    [Test]
    procedure Part_Ctl_GoToKey10()
    begin
        CheckPart('type key:20 key:10',
            'found=No at=10/A then rows 10A 20B 22N 30C 35X ');
    end;

    [Test]
    procedure Part_Ctl_GoToKey30()
    begin
        CheckPart('type key:20 key:30',
            'found=No at=30/C then rows 10A 20B 30C 35X 10030N ');
    end;

    [Test]
    procedure Part_Ctl_GoToKey35()
    begin
        CheckPart('type key:20 key:35',
            'found=No at=35/X then The line cannot be split.');
    end;

    [Test]
    procedure Part_Ctl_First()
    begin
        CheckPart('type key:20 page:First',
            'found=No at=10/A then rows 10A 20B 22N 30C 35X ');
    end;

    [Test]
    procedure Part_Dirty_FF_X()
    begin
        CheckPart('type find:FindFirstField:X',
            'found=Yes at=35/X then The line cannot be split.');
    end;

    [Test]
    procedure Part_Dirty_FF_A()
    begin
        CheckPart('type find:FindFirstField:A',
            'found=Yes at=10/A then rows 10A 20B 22N 30C 35X ');
    end;

    [Test]
    procedure Part_Dirty_FF_Z()
    begin
        CheckPart('type find:FindFirstField:Z',
            'found=No at=35/X then The line cannot be split.');
    end;

    [Test]
    procedure Part_Dirty_FN_X()
    begin
        CheckPart('type find:FindNextField:X',
            'found=No at=35/X then The line cannot be split.');
    end;

    [Test]
    procedure Part_Dirty_FN_C()
    begin
        CheckPart('type find:FindNextField:C',
            'found=Yes at=30/C then rows 10A 20B 30C 35X 10030N ');
    end;

    [Test]
    procedure Part_Dirty_FN_Z()
    begin
        CheckPart('type find:FindNextField:Z',
            'found=No at=35/X then The line cannot be split.');
    end;

    [Test]
    procedure Part_Dirty_FP_X()
    begin
        CheckPart('type find:FindPreviousField:X',
            'found=No at=35/X then The line cannot be split.');
    end;

    [Test]
    procedure Part_Dirty_FP_A()
    begin
        CheckPart('type find:FindPreviousField:A',
            'found=Yes at=10/A then rows 10A 20B 22N 30C 35X ');
    end;

    [Test]
    procedure Part_Dirty_FP_Z()
    begin
        CheckPart('type find:FindPreviousField:Z',
            'found=No at=35/X then The line cannot be split.');
    end;

    [Test]
    procedure Part_Blank_FP_A()
    begin
        CheckPart('new find:FindPreviousField:A',
            'found=Yes at=10/A then rows 10A 13N 20B 30C ');
    end;

    [Test]
    procedure Part_Blank2_FP_A()
    begin
        CheckPart('new new find:FindPreviousField:A',
            'found=Yes at=10/A then rows 10A 12N 20B 30C ');
    end;

    [Test]
    procedure Part_Blank_FF_A()
    begin
        CheckPart('new find:FindFirstField:A',
            'found=Yes at=10/A then rows 10A 13N 20B 30C ');
    end;

    [Test]
    procedure Part_Blank2_FF_C()
    begin
        CheckPart('new new find:FindFirstField:C',
            'found=No at=0/ then rows 10A 16N 20B 30C ');
    end;

    [Test]
    procedure Part_Blank_FN_B()
    begin
        CheckPart('new find:FindNextField:B',
            'found=No at=0/ then rows 10A 16N 20B 30C ');
    end;

    [Test]
    procedure Part_Blank_Previous_FN_B()
    begin
        CheckPart('new page:Previous find:FindNextField:B',
            'found=No at=10/A then rows 10A 13N 20B 30C ');
    end;

    [Test]
    procedure Part_Blank2_FP_B()
    begin
        CheckPart('new new find:FindPreviousField:B',
            'found=No at=0/ then rows 10A 16N 20B 30C ');
    end;

    [Test]
    procedure Part_Blank_FF_Z()
    begin
        CheckPart('new find:FindFirstField:Z',
            'found=No at=0/ then rows 10A 16N 20B 30C ');
    end;

    [Test]
    procedure Part_Blank_FN_Z()
    begin
        CheckPart('new find:FindNextField:Z',
            'found=No at=0/ then rows 10A 16N 20B 30C ');
    end;

    [Test]
    procedure Part_Blank_FP_Z()
    begin
        CheckPart('new find:FindPreviousField:Z',
            'found=No at=0/ then rows 10A 16N 20B 30C ');
    end;

    [Test]
    procedure Part_Blank_Previous_FN_Z()
    begin
        CheckPart('new page:Previous find:FindNextField:Z',
            'found=No at=10/A then rows 10A 13N 20B 30C ');
    end;

    [Test]
    procedure Part_Saved_Next()
    begin
        CheckPart('type key:20 page:Next',
            'found=No at=30/C then rows 10A 20B 30C 35X 10030N ');
    end;

    [Test]
    procedure Part_Saved_Previous()
    begin
        CheckPart('type key:20 page:Previous',
            'found=No at=35/X then The line cannot be split.');
    end;

    [Test]
    procedure Part_Saved_Last()
    begin
        CheckPart('type key:20 page:Last',
            'found=No at=30/C then rows 10A 20B 30C 35X 10030N ');
    end;

    [Test]
    procedure Part_Saved_NextNext()
    begin
        CheckPart('type key:20 page:Next page:Next',
            'found=No at=0/ then rows 10A 20B 30C 35X 20030N ');
    end;

    [Test]
    procedure Part_Saved_PreviousPrevious()
    begin
        CheckPart('type key:20 page:Previous page:Previous',
            'found=No at=10/A then rows 10A 20B 22N 30C 35X ');
    end;

    [Test]
    procedure Part_Saved_FirstNext()
    begin
        CheckPart('type key:20 page:First page:Next',
            'found=No at=35/X then The line cannot be split.');
    end;

    [Test]
    procedure Part_Saved_FirstNextNext()
    begin
        CheckPart('type key:20 page:First page:Next page:Next',
            'found=No at=20/B then rows 10A 20B 25N 30C 35X ');
    end;

    [Test]
    procedure Part_Saved_FirstNextNextNext()
    begin
        CheckPart('type key:20 page:First page:Next page:Next page:Next',
            'found=No at=30/C then rows 10A 20B 30C 35X 10030N ');
    end;

    [Test]
    procedure Part_Saved_LastPrevious()
    begin
        CheckPart('type key:20 page:Last page:Previous',
            'found=No at=20/B then rows 10A 20B 25N 30C 35X ');
    end;

    [Test]
    procedure Part_Saved_LastNext()
    begin
        CheckPart('type key:20 page:Last page:Next',
            'found=No at=0/ then rows 10A 20B 30C 35X 20030N ');
    end;

    [Test]
    procedure Part_Dirty_First()
    begin
        CheckPart('type page:First',
            'found=No at=10/A then rows 10A 20B 22N 30C 35X ');
    end;

    [Test]
    procedure Part_Dirty_Last()
    begin
        CheckPart('type page:Last',
            'found=No at=30/C then rows 10A 20B 30C 35X 10030N ');
    end;

    [Test]
    procedure Part_Dirty_Previous()
    begin
        CheckPart('type page:Previous',
            'found=No at=10/A then rows 10A 20B 22N 30C 35X ');
    end;

    [Test]
    procedure Part_Blank_First()
    begin
        CheckPart('new page:First',
            'found=No at=10/A then rows 10A 13N 20B 30C ');
    end;

    [Test]
    procedure Part_Blank2_First()
    begin
        CheckPart('new new page:First',
            'found=No at=10/A then rows 10A 12N 20B 30C ');
    end;

    [Test]
    procedure Part_Blank_NextNext()
    begin
        CheckPart('new page:Previous page:Next page:Next',
            'found=No at=0/ then rows 10A 16N 20B 30C ');
    end;

    [Test]
    procedure Part_Blank_First_Next_Next()
    begin
        CheckPart('new page:First page:Next page:Next',
            'found=No at=0/ then rows 10A 16N 20B 30C ');
    end;

    [Test]
    procedure Part_BlankAbove_FP_A()
    begin
        CheckPart('new key:20 find:FindPreviousField:A',
            'The row does not exist on the TestPage.');
    end;

    [Test]
    procedure Part_BlankAbove_FP_Z()
    begin
        CheckPart('new key:20 find:FindPreviousField:Z',
            'The row does not exist on the TestPage.');
    end;

    [Test]
    procedure Part_BlankAbove_FF_B()
    begin
        CheckPart('new key:20 find:FindFirstField:B',
            'The row does not exist on the TestPage.');
    end;

    [Test]
    procedure Part_BlankAbove_FN_C()
    begin
        CheckPart('new key:20 find:FindNextField:C',
            'The row does not exist on the TestPage.');
    end;

    [Test]
    procedure Part_BlankBelow_FN_B()
    begin
        CheckPart('new key:10 find:FindNextField:B',
            'found=No at=10/A then rows 10A 13N 20B 30C ');
    end;

    local procedure StepList(var P: TestPage "ASN Lm List"; Op: Text; var Found: Boolean; var At: Text)
    var
        Part: List of [Text];
    begin
        Part := Op.Split(':');
        case Part.Get(1) of
            'type':
                begin
                    P.New();
                    P."Line No.".SetValue(35);
                    P.Tag.SetValue('X');
                end;
            'key':
                P.GoToKey('', Part.Get(2));
            'page':
                case Part.Get(2) of
                    'First':
                        P.First();
                    'Last':
                        P.Last();
                    'Next':
                        P.Next();
                    'Previous':
                        P.Previous();
                end;
            'new':
                P.New();
            'commit':
                Commit();
            'sck':
                P.Filter.SetCurrentKey("Head Code", "Line No.");
            'miss':
                begin
                    if Part.Get(2) = 'FindFirstField' then
                        asserterror P.FindFirstField(P.Tag, 'Z');
                    if Part.Get(2) = 'FindNextField' then
                        asserterror P.FindNextField(P.Tag, 'Z');
                    if Part.Get(2) = 'FindPreviousField' then
                        asserterror P.FindPreviousField(P.Tag, 'Z');
                    At := GetLastErrorText() + ' | ';
                end;
            'find':
                case Part.Get(2) of
                    'FindFirstField':
                        Found := P.FindFirstField(P.Tag, Part.Get(3));
                    'FindNextField':
                        Found := P.FindNextField(P.Tag, Part.Get(3));
                    'FindPreviousField':
                        Found := P.FindPreviousField(P.Tag, Part.Get(3));
                end;
        end;
    end;

    local procedure CheckList(Ops: Text; Expected: Text)
    var
        P: TestPage "ASN Lm List";
        Found: Boolean;
        At: Text;
        Op: Text;
    begin
        Seed('');
        P.OpenEdit();
        P.First();
        if Expected = 'The row does not exist on the TestPage.' then begin
            asserterror
                foreach Op in Ops.Split(' ') do
                    StepList(P, Op, Found, At);
            Same(Expected, GetLastErrorText());
            exit;
        end;
        foreach Op in Ops.Split(' ') do
            StepList(P, Op, Found, At);
        At += P."Line No.".Value + '/' + P.Tag.Value;
        asserterror
        begin
            P.New();
            P.Tag.SetValue('N');
            P.Close();
            Error('rows %1', Rows());
        end;
        Same(Expected, StrSubstNo('found=%1 at=%2 then %3', Found, At, GetLastErrorText()));
    end;

    local procedure StepPart(var P: TestPage "ASN Lm Card"; Op: Text; var Found: Boolean; var At: Text)
    var
        Part: List of [Text];
    begin
        Part := Op.Split(':');
        case Part.Get(1) of
            'type':
                begin
                    P.Lines.New();
                    P.Lines."Line No.".SetValue(35);
                    P.Lines.Tag.SetValue('X');
                end;
            'key':
                P.Lines.GoToKey('H1', Part.Get(2));
            'page':
                case Part.Get(2) of
                    'First':
                        P.Lines.First();
                    'Last':
                        P.Lines.Last();
                    'Next':
                        P.Lines.Next();
                    'Previous':
                        P.Lines.Previous();
                end;
            'new':
                P.Lines.New();
            'commit':
                Commit();
            'sck':
                P.Lines.Filter.SetCurrentKey("Head Code", "Line No.");
            'miss':
                begin
                    if Part.Get(2) = 'FindFirstField' then
                        asserterror P.Lines.FindFirstField(P.Lines.Tag, 'Z');
                    if Part.Get(2) = 'FindNextField' then
                        asserterror P.Lines.FindNextField(P.Lines.Tag, 'Z');
                    if Part.Get(2) = 'FindPreviousField' then
                        asserterror P.Lines.FindPreviousField(P.Lines.Tag, 'Z');
                    At := GetLastErrorText() + ' | ';
                end;
            'find':
                case Part.Get(2) of
                    'FindFirstField':
                        Found := P.Lines.FindFirstField(P.Lines.Tag, Part.Get(3));
                    'FindNextField':
                        Found := P.Lines.FindNextField(P.Lines.Tag, Part.Get(3));
                    'FindPreviousField':
                        Found := P.Lines.FindPreviousField(P.Lines.Tag, Part.Get(3));
                end;
        end;
    end;

    local procedure CheckPart(Ops: Text; Expected: Text)
    var
        P: TestPage "ASN Lm Card";
        Found: Boolean;
        At: Text;
        Op: Text;
    begin
        Seed('H1');
        P.OpenEdit();
        P.Lines.First();
        if Expected = 'The row does not exist on the TestPage.' then begin
            asserterror
                foreach Op in Ops.Split(' ') do
                    StepPart(P, Op, Found, At);
            Same(Expected, GetLastErrorText());
            exit;
        end;
        foreach Op in Ops.Split(' ') do
            StepPart(P, Op, Found, At);
        At += P.Lines."Line No.".Value + '/' + P.Lines.Tag.Value;
        asserterror
        begin
            P.Lines.New();
            P.Lines.Tag.SetValue('N');
            P.Close();
            Error('rows %1', Rows());
        end;
        Same(Expected, StrSubstNo('found=%1 at=%2 then %3', Found, At, GetLastErrorText()));
    end;

    local procedure Same(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('BC gives <%1>, got <%2>', Expected, Actual);
    end;

    local procedure Seed(HeadCode: Code[10])
    var
        Row: Record "ASN Lm Row";
        Head: Record "ASN Lm Head";
    begin
        Row.DeleteAll();
        Put(HeadCode, 10, 'A');
        Put(HeadCode, 20, 'B');
        Put(HeadCode, 30, 'C');
        Head.DeleteAll();
        Head.Id := 1;
        Head.Code := HeadCode;
        Head.Insert();
        Commit();
    end;

    local procedure Put(HeadCode: Code[10]; No: Integer; Tag: Code[10])
    var
        Row: Record "ASN Lm Row";
    begin
        Row."Head Code" := HeadCode;
        Row."Line No." := No;
        Row.Tag := Tag;
        Row.Insert();
    end;

    local procedure Rows() Result: Text
    var
        Row: Record "ASN Lm Row";
    begin
        if Row.FindSet() then
            repeat
                Result += Format(Row."Line No.", 0, 9) + Row.Tag + ' ';
            until Row.Next() = 0;
    end;
}
