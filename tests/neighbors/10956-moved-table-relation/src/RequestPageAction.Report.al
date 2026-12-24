// The body of a trigger of a modify block of a request page action is not analyzed (5647, 5648, 5668, 5669): the Moved
// table named there gives no AL0797 on BC and in the runner, on main and on head alike. The shapes that give AL0797 (a
// control, an action, a data item, a base field) are Rust tests: a_modify_block_in_an_extension_is_judged_whatever_the_state_of_its_base_member.
report 50160 "NB Request Report"
{
    dataset
    {
        dataitem(Src; "NB Source")
        {
        }
    }
    requestpage
    {
        actions
        {
            area(Processing)
            {
                action(NbAct)
                {
                }
            }
        }
    }
}

reportextension 50161 "NB Request Report Ext" extends "NB Request Report"
{
    requestpage
    {
        actions
        {
            modify(NbAct)
            {
                trigger OnAfterAction()
                var
                    Held: Record "NB Moved Target";
                    Id: Integer;
                begin
                    Id := Database::"NB Moved Target";
                    Held.Init();
                end;
            }
        }
    }
}
