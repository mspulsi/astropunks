# Supabase is the hosted backend from the start

Course Option 2 requires full CRUD on meaningful data, hosted on the public internet, so the backend can't wait until after the game works. We use Supabase (Postgres, Auth, auto-generated REST) called from Godot over plain HTTP. Auth is email and password; Sign in with Apple is deferred. We rejected Firebase (NoSQL fits the relational Profile/Loadout/Cosmetic data poorly) and AWS or Cloud Run (more infrastructure than the project needs).
