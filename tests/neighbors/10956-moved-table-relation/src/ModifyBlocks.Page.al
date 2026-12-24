// Modify blocks that name a live table only: the member is looked up in its own part (layout or actions), the page is
// not marked, and nothing Moved is named. Compiles and runs the same on main and on head. The shapes with a Moved table
// named in a modify trigger give AL0797 on BC (must-not-compile 5682 to 5763) and are Rust tests in
// crates/al-sema/src/alcodes/tests/moved_table_references.rs.
page 50170 "NB Modify Page"
{
    SourceTable = "NB Twin";
    layout
    {
        area(Content)
        {
            field(NbCode; Rec."Code") { }
        }
    }
    actions
    {
        area(Processing)
        {
            action(NbAction) { }
        }
    }
}

pageextension 50171 "NB Modify Page Ext" extends "NB Modify Page"
{
    layout
    {
        modify(NbCode)
        {
            trigger OnAfterValidate()
            var
                Live: Record "NB Twin";
            begin
                Live.Init();
            end;
        }
    }
    actions
    {
        modify(NbAction)
        {
            trigger OnAfterAction()
            var
                Live: Record "NB Twin";
            begin
                Live.Init();
            end;
        }
    }
}
