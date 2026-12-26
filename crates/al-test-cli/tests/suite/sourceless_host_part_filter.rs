//! A TestPage filter on a part of a page without a source table (al-runner issue 11239, `pages::sourceless_host_filter`):
//! each of its two gates refuses, where the runner panicked before. The pages are those of the neighbor app
//! (tests/neighbors/11239-part-filter-panic). The corpus cells are testpage/parts/NoSrcHostPartFilter.al.

use al_testrun::Outcome;

const ASSERT: &str = include_str!("../../../../tests/neighbors/11239-part-filter-panic/src/Assert.al");
const OBJECTS: &str = include_str!("../../../../tests/neighbors/11239-part-filter-panic/src/Objects.al");
const TESTS: &str = include_str!("../../../../tests/neighbors/11239-part-filter-panic/src/Tests.al");

/// The extra codeunits: one per refusal of the gates (`measured_reread`, `served`, and the limit after a served filter),
/// each making one call or starting from one state they refuse, and `NB SL Assert Equals`, which is served.
const FILTER_AT_OPEN: &str = r#"
codeunit 79850 "NB SL View Filter At Open"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenView();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Lines.Next();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Host.Lines.First();
        Host.Lines.Next();
        Host.Close();
    end;
}

codeunit 79851 "NB SL View No Refilter"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenView();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Lines.Next();
        Host.Build.Invoke();
        Host.Lines.First();
        Host.Close();
    end;
}

codeunit 79852 "NB SL View Two Open Filters"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenView();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Host.Lines.First();
        Host.Close();
    end;
}

codeunit 79854 "NB SL View Open Range"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenView();
        Host.Lines.Filter.SetFilter("Component No.", 'S*');
        Host.Close();
    end;
}

codeunit 79855 "NB SL Key After Action"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Lines.Next();
        Host.Build.Invoke();
        Host.Lines.Filter.SetCurrentKey("Component No.");
        Host.Lines.First();
        Host.Lines.Next();
        Host.Close();
    end;
}

codeunit 79713 "NB SL Primary Key After Action"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Lines.Next();
        Host.Build.Invoke();
        Host.Lines.Filter.SetCurrentKey("Line No.");
        Host.Close();
    end;
}

table 79705 "NB SL Pair Row"
{
    fields
    {
        field(1; "Line No."; Integer) { }
        field(2; "Component No."; Code[20]) { }
    }

    keys
    {
        key(PK; "Line No.") { Clustered = true; }
        key(Component; "Component No.", "Line No.") { }
    }
}

page 79759 "NB SL Pair Part"
{
    PageType = ListPart;
    SourceTable = "NB SL Pair Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ComponentNo; Rec."Component No.") { ApplicationArea = All; }
            }
        }
    }

    procedure Refill()
    begin
        Rec.Reset();
        Rec.DeleteAll();
        Rec.Init();
        Rec."Line No." := 1;
        Rec."Component No." := 'WHEEL';
        Rec.Insert();
        Rec."Line No." := 2;
        Rec."Component No." := 'SADDLE';
        Rec.Insert();
        CurrPage.Update(false);
    end;
}

page 79758 "NB SL Pair Host"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "NB SL Pair Part") { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Build) { ApplicationArea = All; trigger OnAction() begin CurrPage.Lines.Page.Refill(); end; }
        }
    }
}

codeunit 79732 "NB SL Key Within Longer"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Pair Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Lines.Next();
        Host.Build.Invoke();
        Host.Lines.Filter.SetCurrentKey("Component No.");
        Host.Close();
    end;
}

codeunit 79714 "NB SL Two Fields After Action"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Lines.Next();
        Host.Build.Invoke();
        Host.Lines.Filter.SetCurrentKey("Component No.", "Line No.");
        Host.Close();
    end;
}

codeunit 79857 "NB SL View Key After Action"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenView();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Lines.Next();
        Host.Build.Invoke();
        Host.Lines.Filter.SetCurrentKey("Component No.");
        Host.Close();
    end;
}

codeunit 79858 "NB SL Key After Ranged"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Extra Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Lines.Next();
        Host.Ranged.Invoke();
        Host.Lines.Filter.SetCurrentKey("Component No.");
        Host.Close();
    end;
}

codeunit 79860 "NB SL View No Look Before Action"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenView();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Build.Invoke();
        Host.Close();
    end;
}

codeunit 79861 "NB SL View Value Before First"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenView();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.ComponentNo.Value();
        Host.Close();
    end;
}

codeunit 79862 "NB SL View Refill Blank"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenView();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Lines.Next();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", '');
        Host.Close();
    end;
}

codeunit 79863 "NB SL View Refill Other Field"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenView();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Lines.Next();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Line No.", '1');
        Host.Close();
    end;
}

codeunit 79864 "NB SL View Refill No Update"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Extra Host";
    begin
        Host.OpenView();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Lines.Next();
        Host.Quiet.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Host.Close();
    end;
}

codeunit 79865 "NB SL View Key After Empty"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenView();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Lines.Next();
        Host.Build.Invoke();
        Host.Lines.Filter.SetCurrentKey("Component No.");
        Host.Close();
    end;
}

codeunit 79870 "NB SL View Refill No Reset"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Extra Host";
    begin
        Host.OpenView();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Lines.Next();
        Host.Keep.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Host.Close();
    end;
}

codeunit 79872 "NB SL Key After Emptied"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Extra Host";
        Assert: Codeunit Assert;
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Lines.Next();
        Host.Empty.Invoke();
        Host.Lines.Filter.SetCurrentKey("Component No.");
        Assert.IsFalse(Host.Lines.First(), 'first');
        Assert.IsFalse(Host.Lines.Next(), 'next');
        Host.Close();
    end;
}

codeunit 79873 "NB SL Key After Descending Refill"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Extra Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Lines.Next();
        Host.Down.Invoke();
        Host.Lines.Filter.SetCurrentKey("Component No.");
        Host.Close();
    end;
}

codeunit 79875 "NB SL View No Repeater"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Bare Host";
    begin
        Host.OpenView();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Close();
    end;
}

page 79876 "NB SL Bare Part"
{
    PageType = ListPart;
    SourceTable = "NB SL Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            field(ComponentNo; Rec."Component No.") { ApplicationArea = All; }
        }
    }
}

page 79877 "NB SL Bare Host"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "NB SL Bare Part") { ApplicationArea = All; }
        }
    }
}

codeunit 79792 "NB SL Previous After"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Host.Lines.First();
        Host.Lines.Previous();
        Host.Close();
    end;
}

codeunit 79793 "NB SL No Look"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Host.Lines.First();
        Host.Close();
    end;
}

codeunit 79794 "NB SL Empty Value"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Extra Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Empty.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');

        Host.Close();
    end;
}

codeunit 79795 "NB SL Host Update"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Extra Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.BuildAndUpdate.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');

        Host.Close();
    end;
}

codeunit 79796 "NB SL Saved Update"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Extra Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.SaveBuild.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');

        Host.Close();
    end;
}

page 79797 "NB SL Extra Part"
{
    PageType = ListPart;
    SourceTable = "NB SL Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ComponentNo; Rec."Component No.") { ApplicationArea = All; }
            }
        }
    }

    procedure Refill()
    begin
        Rec.Reset();
        Rec.DeleteAll();
        Rec.Init();
        Rec."Line No." := 1;
        Rec."Component No." := 'WHEEL';
        Rec.Insert();
        Rec."Line No." := 2;
        Rec."Component No." := 'SADDLE';
        Rec.Insert();
        CurrPage.Update(false);
    end;

    procedure SaveRefill()
    begin
        Rec.Reset();
        Rec.DeleteAll();
        Rec.Init();
        Rec."Line No." := 1;
        Rec."Component No." := 'WHEEL';
        Rec.Insert();
        Rec."Line No." := 2;
        Rec."Component No." := 'SADDLE';
        Rec.Insert();
        CurrPage.Update(true);
        CurrPage.Update(false);
    end;

    procedure Ranged()
    begin
        Refill();
        Rec.SetRange("Component No.", 'WHEEL');
        CurrPage.Update(false);
    end;

    procedure Quiet()
    begin
        Rec.Reset();
        Rec.DeleteAll();
        Rec.Init();
        Rec."Line No." := 1;
        Rec."Component No." := 'WHEEL';
        Rec.Insert();
    end;

    procedure Keep()
    begin
        Rec.DeleteAll();
        Rec.Init();
        Rec."Line No." := 1;
        Rec."Component No." := 'WHEEL';
        Rec.Insert();
        CurrPage.Update(false);
    end;

    procedure Down()
    begin
        Refill();
        Rec.SetAscending("Line No.", false);
        CurrPage.Update(false);
    end;

    procedure Empty()
    begin
        Rec.Reset();
        Rec.DeleteAll();
        CurrPage.Update(false);
    end;
}

page 79798 "NB SL Extra Host"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "NB SL Extra Part") { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Build) { ApplicationArea = All; trigger OnAction() begin CurrPage.Lines.Page.Refill(); end; }
            action(SaveBuild) { ApplicationArea = All; trigger OnAction() begin CurrPage.Lines.Page.SaveRefill(); end; }
            action(Ranged) { ApplicationArea = All; trigger OnAction() begin CurrPage.Lines.Page.Ranged(); end; }
            action(Quiet) { ApplicationArea = All; trigger OnAction() begin CurrPage.Lines.Page.Quiet(); end; }
            action(Keep) { ApplicationArea = All; trigger OnAction() begin CurrPage.Lines.Page.Keep(); end; }
            action(Down) { ApplicationArea = All; trigger OnAction() begin CurrPage.Lines.Page.Down(); end; }
            action(Empty) { ApplicationArea = All; trigger OnAction() begin CurrPage.Lines.Page.Empty(); end; }
            action(BuildAndUpdate) { ApplicationArea = All; trigger OnAction() begin CurrPage.Lines.Page.Refill(); CurrPage.Update(false); end; }
        }
    }
}

codeunit 79791 "NB SL Filter After Write"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Lines.ComponentNo.SetValue('BELL');
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Host.Close();
    end;
}
codeunit 79780 "NB SL Action After"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Host.Build.Invoke();
        Host.Close();
    end;
}

codeunit 79781 "NB SL First Twice"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Host.Lines.First();
        Host.Lines.First();
        Host.Close();
    end;
}

codeunit 79782 "NB SL Get Filter"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Host.Lines.Filter.GetFilter("Component No.");
        Host.Close();
    end;
}

codeunit 79783 "NB SL Other Key"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", '');
        Host.Lines.Filter.SetCurrentKey("Line No.");
        Host.Lines.First();
        Host.Close();
    end;
}

codeunit 79784 "NB SL Key Value Filter"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Host.Lines.Filter.SetCurrentKey("Component No.");
        Host.Close();
    end;
}

codeunit 79785 "NB SL Two Actions"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Build.Invoke();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Host.Close();
    end;
}

codeunit 79787 "NB SL Filter Key Field"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Line No.", '1');
        Host.Close();
    end;
}

page 79801 "NB SL Column Part"
{
    PageType = ListPart;
    SourceTable = "NB SL Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ComponentNo; Rec."Component No.") { ApplicationArea = All; }
                field(LineNo; Rec."Line No.") { ApplicationArea = All; }
            }
        }
    }

    procedure Refill()
    begin
        Rec.Reset();
        Rec.DeleteAll();
        Rec.Init();
        Rec."Line No." := 1;
        Rec."Component No." := 'WHEEL';
        Rec.Insert();
        Rec."Line No." := 2;
        Rec."Component No." := 'SADDLE';
        Rec.Insert();
        CurrPage.Update(false);
    end;
}

page 79802 "NB SL Column Host"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "NB SL Column Part") { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Build) { ApplicationArea = All; trigger OnAction() begin CurrPage.Lines.Page.Refill(); end; }
            action(BuildAndFail) { ApplicationArea = All; trigger OnAction() begin CurrPage.Lines.Page.Refill(); Error('after the refill'); end; }
        }
    }
}

codeunit 79788 "NB SL Read Unmoved"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Host.Lines.ComponentNo.Value();
        Host.Close();
    end;
}

codeunit 79789 "NB SL Read Other Column"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Column Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Host.Lines.First();
        Host.Lines.LineNo.Value();
        Host.Close();
    end;
}

codeunit 79799 "NB SL Ascending True"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", '');
        Host.Lines.Filter.Ascending(true);
        Host.Lines.First();
        Host.Close();
    end;
}

codeunit 79800 "NB SL Failed Action"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Column Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        asserterror Host.BuildAndFail.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Host.Close();
    end;
}

codeunit 79786 "NB SL Clear Other Column"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Line No.", '');
        Host.Lines.First();
        Host.Close();
    end;
}

codeunit 79804 "NB SL First Filter Other Field"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Line No.", '2');
        Host.Lines.First();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Host.Close();
    end;
}

codeunit 79805 "NB SL First Filter Cleared"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'S*');
        Host.Lines.First();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Host.Close();
    end;
}

codeunit 79806 "NB SL Ascending Read"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", '');
        Message(Format(Host.Lines.Filter.Ascending()));
        Host.Close();
    end;
}

codeunit 79807 "NB SL Reopened"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Host.Lines.First();
        Host.Close();
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Host.Lines.First();
        Host.Close();
    end;
}

table 79810 "NB SL Two Col"
{
    fields
    {
        field(1; "Line No."; Integer) { }
        field(2; "Component No."; Code[20]) { }
        field(3; Other; Code[20]) { }
    }
    keys
    {
        key(PK; "Line No.") { Clustered = true; }
        key(Component; "Component No.") { }
        key(Other; Other) { }
    }
}

page 79811 "NB SL Two Col Part"
{
    PageType = ListPart;
    SourceTable = "NB SL Two Col";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ComponentNo; Rec."Component No.") { ApplicationArea = All; }
            }
        }
    }

    procedure Refill()
    begin
        Rec.Reset();
        Rec.DeleteAll();
        Add(1, 'WHEEL', 'C');
        Add(2, 'SADDLE', 'A');
        CurrPage.Update(false);
    end;

    procedure Quiet()
    begin
        Rec.Reset();
        Rec.DeleteAll();
        Add(1, 'WHEEL', 'C');
        Add(2, 'SADDLE', 'A');
    end;

    procedure More()
    begin
        Add(1 + 10, 'WHEEL', 'C');
        Add(2 + 10, 'SADDLE', 'A');
        CurrPage.Update(false);
    end;

    local procedure Add(LineNo: Integer; ComponentNo: Code[20]; OtherValue: Code[20])
    begin
        Rec.Init();
        Rec."Line No." := LineNo;
        Rec."Component No." := ComponentNo;
        Rec.Other := OtherValue;
        Rec.Insert();
    end;
}

page 79812 "NB SL Two Col Host"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "NB SL Two Col Part") { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Build) { ApplicationArea = All; trigger OnAction() begin CurrPage.Lines.Page.Refill(); end; }
            action(Quiet) { ApplicationArea = All; trigger OnAction() begin CurrPage.Lines.Page.Quiet(); end; }
            action(More) { ApplicationArea = All; trigger OnAction() begin CurrPage.Lines.Page.More(); end; }
        }
    }
}

codeunit 79813 "NB SL Unshown Filter"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Two Col Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter(Other, 'C');
        Host.Lines.First();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter(Other, 'A');
        Host.Close();
    end;
}

codeunit 79814 "NB SL Unshown Key"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Two Col Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", '');
        Host.Lines.Filter.SetCurrentKey(Other);
        Host.Lines.First();
        Host.Close();
    end;
}

codeunit 79815 "NB SL Unshown Clear"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Two Col Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.More.Invoke();
        Host.Lines.Filter.SetFilter(Other, '');
        Host.Close();
    end;
}

codeunit 79816 "NB SL No Reset"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Two Col Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.More.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Host.Close();
    end;
}

codeunit 79817 "NB SL Quiet First"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Two Col Host";
    begin
        Host.OpenEdit();
        Host.Quiet.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Host.Close();
    end;
}

codeunit 79818 "NB SL Blank Value"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Two Col Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", '''''');
        Host.Close();
    end;
}

codeunit 79819 "NB SL Same Value"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Two Col Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Close();
    end;
}

codeunit 79820 "NB SL View Write Blank"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenView();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Lines.Next();
        Host.Lines.ComponentNo.SetValue('BELL');
        Host.Close();
    end;
}

codeunit 79803 "NB SL Assert Equals"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Host.Lines.First();
        Host.Lines.ComponentNo.AssertEquals('WHEEL');
        Host.Close();
    end;
}

page 79820 "NB SL Notify Part"
{
    PageType = ListPart;
    SourceTable = "NB SL Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ComponentNo; Rec."Component No.") { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Notify) { ApplicationArea = All; trigger OnAction() begin Message('Notified'); end; }
        }
    }

    procedure Refill()
    begin
        Rec.Reset();
        Rec.DeleteAll();
        Rec.Init();
        Rec."Line No." := 1;
        Rec."Component No." := 'WHEEL';
        Rec.Insert();
        Rec."Line No." := 2;
        Rec."Component No." := 'SADDLE';
        Rec.Insert();
        CurrPage.Update(false);
    end;
}

page 79821 "NB SL Notify Host"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "NB SL Notify Part") { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Build) { ApplicationArea = All; trigger OnAction() begin CurrPage.Lines.Page.Refill(); end; }
        }
    }
}

codeunit 79822 "NB SL Read In Handler"
{
    Subtype = Test;

    var
        Host: TestPage "NB SL Notify Host";
        Seen: Text;

    [Test]
    [HandlerFunctions('ReadPart')]
    procedure Run()
    begin
        Host.OpenEdit();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Lines.First();
        Host.Lines.Notify.Invoke();
        Host.Build.Invoke();
        Host.Lines.Filter.SetFilter("Component No.", 'WHEEL');
        Host.Close();
    end;

    [MessageHandler]
    procedure ReadPart(Text: Text[1024])
    begin
        Seen := Host.Lines.ComponentNo.Value();
    end;
}
"#;

/// The codeunits refused after a served filter.
const AFTER_SERVED: [&str; 21] = [
    "NB SL View Refill No Reset",
    "NB SL View No Look Before Action",
    "NB SL View Value Before First",
    "NB SL View Refill Blank",
    "NB SL View Refill Other Field",
    "NB SL View Refill No Update",
    "NB SL View Key After Empty",
    "NB SL View No Refilter",
    "NB SL View Two Open Filters",
    "NB SL Read In Handler",
    "NB SL Unshown Key",
    "NB SL Ascending Read",
    "NB SL Read Unmoved",
    "NB SL Read Other Column",
    "NB SL Ascending True",
    "NB SL Previous After",
    "NB SL Action After",
    "NB SL First Twice",
    "NB SL Get Filter",
    "NB SL Other Key",
    "NB SL Key Value Filter",
];

fn assert_refused(codeunit: &str) {
    let app = format!("{ASSERT}{OBJECTS}{TESTS}{FILTER_AT_OPEN}");
    let outcomes = al_testkit::outcomes_and_marks_in(&app, codeunit);
    assert_eq!(outcomes.len(), 1, "{codeunit}: {outcomes:?}");
    let (_, outcome, marks) = &outcomes[0];
    assert!(
        matches!(outcome, Outcome::NotRun(why) if why.contains("on a part of a page without a source table")),
        "{codeunit}: {outcome:?}"
    );
    // A refusal after a served filter leaves that filter's mark.
    assert!(
        marks.is_empty() || AFTER_SERVED.contains(&codeunit),
        "{codeunit}: {marks:?}"
    );
}

#[test]
fn a_read_after_the_refill_without_a_new_filter_is_refused() {
    assert_refused("NB SL View No Refilter");
}

#[test]
fn a_second_filter_on_the_empty_part_is_refused() {
    assert_refused("NB SL View Two Open Filters");
}

#[test]
fn a_range_filter_on_the_empty_part_is_refused() {
    assert_refused("NB SL View Open Range");
}

#[test]
fn a_key_right_after_the_second_action_of_another_shape_is_refused() {
    let app = format!("{ASSERT}{OBJECTS}{TESTS}{FILTER_AT_OPEN}");
    for codeunit in [
        "NB SL View Key After Action",
        "NB SL Key After Ranged",
        "NB SL Primary Key After Action",
        "NB SL Two Fields After Action",
        "NB SL Key Within Longer",
    ] {
        let outcomes = al_testkit::outcomes_and_marks_in(&app, codeunit);
        assert!(
            matches!(outcomes.as_slice(), [(_, Outcome::NotRun(why), _)] if why.starts_with("SetCurrentKey() on a part whose view")),
            "{codeunit}: {outcomes:?}"
        );
    }
}

#[test]
fn a_filter_on_a_view_hosts_empty_part_is_served() {
    let app = format!("{ASSERT}{OBJECTS}{TESTS}{FILTER_AT_OPEN}");
    let outcomes = al_testkit::outcomes_and_marks_in(&app, "NB SL View Filter At Open");
    assert!(
        matches!(outcomes.as_slice(), [(_, Outcome::Pass, marks)] if !marks.is_empty()),
        "{outcomes:?}"
    );
}

#[test]
fn a_key_right_after_the_second_action_is_served() {
    let app = format!("{ASSERT}{OBJECTS}{TESTS}{FILTER_AT_OPEN}");
    let outcomes = al_testkit::outcomes_and_marks_in(&app, "NB SL Key After Action");
    assert!(
        matches!(outcomes.as_slice(), [(_, Outcome::Pass, marks)] if !marks.is_empty()),
        "{outcomes:?}"
    );
}

#[test]
fn a_refill_without_a_look_at_the_empty_part_is_refused() {
    assert_refused("NB SL View No Look Before Action");
}

#[test]
fn a_value_read_before_first_on_the_empty_part_is_refused() {
    assert_refused("NB SL View Value Before First");
}

#[test]
fn a_blank_filter_after_the_empty_look_is_refused() {
    assert_refused("NB SL View Refill Blank");
}

#[test]
fn another_fields_filter_after_the_empty_look_is_refused() {
    assert_refused("NB SL View Refill Other Field");
}

#[test]
fn a_refill_without_an_update_after_the_empty_look_is_refused() {
    assert_refused("NB SL View Refill No Update");
}

#[test]
fn a_key_after_the_empty_look_is_refused() {
    assert_refused("NB SL View Key After Empty");
}

#[test]
fn a_refill_that_keeps_the_filter_after_the_empty_look_is_refused() {
    assert_refused("NB SL View Refill No Reset");
}

#[test]
fn a_key_over_a_part_left_descending_is_refused() {
    let app = format!("{ASSERT}{OBJECTS}{TESTS}{FILTER_AT_OPEN}");
    let outcomes = al_testkit::outcomes_and_marks_in(&app, "NB SL Key After Descending Refill");
    assert!(
        matches!(outcomes.as_slice(), [(_, Outcome::NotRun(why), _)] if why.starts_with("SetCurrentKey() on a part whose view")),
        "{outcomes:?}"
    );
}

#[test]
fn a_key_over_an_emptied_part_is_served() {
    let app = format!("{ASSERT}{OBJECTS}{TESTS}{FILTER_AT_OPEN}");
    let outcomes = al_testkit::outcomes_and_marks_in(&app, "NB SL Key After Emptied");
    assert!(
        matches!(outcomes.as_slice(), [(_, Outcome::Pass, marks)] if !marks.is_empty()),
        "{outcomes:?}"
    );
}

#[test]
fn a_filter_on_an_empty_part_without_a_repeater_is_refused() {
    assert_refused("NB SL View No Repeater");
}

#[test]
fn a_filter_after_a_test_write_on_the_part_is_refused() {
    assert_refused("NB SL Filter After Write");
}

#[test]
fn a_move_the_probe_did_not_make_after_a_served_filter_is_refused() {
    assert_refused("NB SL Previous After");
}

#[test]
fn a_filter_without_a_look_at_the_earlier_one_is_refused() {
    assert_refused("NB SL No Look");
}

#[test]
fn a_value_filter_over_an_emptied_part_is_refused() {
    assert_refused("NB SL Empty Value");
}

#[test]
fn a_filter_after_the_hosts_own_update_is_refused() {
    assert_refused("NB SL Host Update");
}

#[test]
fn a_filter_after_a_saving_update_of_the_part_is_refused() {
    assert_refused("NB SL Saved Update");
}

#[test]
fn a_host_action_after_a_served_filter_is_refused() {
    assert_refused("NB SL Action After");
}

#[test]
fn a_second_first_after_a_served_filter_is_refused() {
    assert_refused("NB SL First Twice");
}

#[test]
fn a_filter_read_the_probe_did_not_make_is_refused() {
    assert_refused("NB SL Get Filter");
}

#[test]
fn a_key_the_probe_did_not_set_is_refused() {
    assert_refused("NB SL Other Key");
}

#[test]
fn a_key_over_a_value_filter_is_refused() {
    assert_refused("NB SL Key Value Filter");
}

#[test]
fn a_second_action_more_than_the_probe_made_is_refused() {
    assert_refused("NB SL Two Actions");
}

#[test]
fn a_filter_on_a_primary_key_field_is_refused() {
    assert_refused("NB SL Filter Key Field");
}

#[test]
fn a_value_read_before_a_move_is_refused() {
    assert_refused("NB SL Read Unmoved");
}

#[test]
fn a_read_of_a_column_no_probe_read_is_refused() {
    assert_refused("NB SL Read Other Column");
}

#[test]
fn an_order_the_probe_did_not_set_is_refused() {
    assert_refused("NB SL Ascending True");
}

#[test]
fn a_filter_after_a_failed_action_is_refused() {
    assert_refused("NB SL Failed Action");
}

#[test]
fn a_clear_of_a_column_the_test_did_not_filter_is_refused() {
    assert_refused("NB SL Clear Other Column");
}

#[test]
fn a_first_filter_on_another_field_is_refused() {
    assert_refused("NB SL First Filter Other Field");
}

#[test]
fn a_first_filter_that_is_no_one_value_is_refused() {
    assert_refused("NB SL First Filter Cleared");
}

#[test]
fn an_order_read_after_a_served_filter_is_refused() {
    assert_refused("NB SL Ascending Read");
}

#[test]
fn a_filter_on_a_column_the_part_does_not_show_is_refused() {
    assert_refused("NB SL Unshown Filter");
}

#[test]
fn a_key_on_a_column_the_part_does_not_show_is_refused() {
    assert_refused("NB SL Unshown Key");
}

#[test]
fn a_clear_that_names_another_column_is_refused() {
    assert_refused("NB SL Unshown Clear");
}

#[test]
fn a_filter_over_the_earlier_one_still_on_rec_is_refused() {
    assert_refused("NB SL No Reset");
}

/// The handler of the part's action reads the part while the action's call still runs: no probe has such a call.
#[test]
fn a_filter_after_a_call_that_ran_inside_another_one_is_refused() {
    assert_refused("NB SL Read In Handler");
}

#[test]
fn a_first_refill_without_an_update_is_refused() {
    assert_refused("NB SL Quiet First");
}

#[test]
fn a_filter_on_a_blank_value_is_refused() {
    assert_refused("NB SL Blank Value");
}

/// The new rows have the keys of the held ones: `part_update_left_view.rs` refuses `First`.
#[test]
fn a_second_filter_on_the_rows_already_held_is_refused() {
    let app = format!("{ASSERT}{OBJECTS}{TESTS}{FILTER_AT_OPEN}");
    let outcomes = al_testkit::outcomes_and_marks_in(&app, "NB SL Same Value");
    assert!(
        matches!(outcomes.as_slice(), [(_, Outcome::NotRun(why), _)] if why.starts_with("First() on a part whose view")),
        "{outcomes:?}"
    );
}

/// BC shows the typed row under the filter (corpus PR 2776).
#[test]
fn a_write_on_the_blank_line_of_a_view_host_is_refused() {
    let app = format!("{ASSERT}{OBJECTS}{TESTS}{FILTER_AT_OPEN}");
    let outcomes = al_testkit::outcomes_and_marks_in(&app, "NB SL View Write Blank");
    assert!(
        matches!(outcomes.as_slice(), [(_, Outcome::NotRun(why), _)] if why.contains("on a part of a page without a source table")),
        "{outcomes:?}"
    );
}

/// The progress starts over with the page (`PageState::forget_pinned_scenario`).
#[test]
fn a_filter_after_the_host_reopened_is_served_again() {
    let app = format!("{ASSERT}{OBJECTS}{TESTS}{FILTER_AT_OPEN}");
    let outcomes = al_testkit::outcomes_and_marks_in(&app, "NB SL Reopened");
    assert!(
        matches!(outcomes.as_slice(), [(_, Outcome::Pass, marks)] if !marks.is_empty()),
        "{outcomes:?}"
    );
}

/// `AssertEquals` reads the value as `Value()` does (the maintainer's round 2 review of PR 11449).
#[test]
fn an_assert_equals_after_a_served_filter_is_served() {
    let app = format!("{ASSERT}{OBJECTS}{TESTS}{FILTER_AT_OPEN}");
    let outcomes = al_testkit::outcomes_and_marks_in(&app, "NB SL Assert Equals");
    assert!(
        matches!(outcomes.as_slice(), [(_, Outcome::Pass, marks)] if !marks.is_empty()),
        "{outcomes:?}"
    );
}
