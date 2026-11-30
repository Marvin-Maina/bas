import { createContext, useContext, useEffect, useState} from 'react'
import { supabase } from '../lib/supabase'

const AuthContext = createContext(null)

export const useAuth = () => useContext(AuthContext)

export function AuthProvider({children}) {
    const [session, setSession] = useState(null)
    const [role, setRole] = useState(null)
    const [loading, setLoading] = useState(true)


    useEffect(() => {
        supabase.auth.getSession().then(({ data}) => setSession(data.session))
        const {data: sub } = supabase.auth.onAuthStateChange((_e, s) => setSession(s))
        return () => sub.subscription.unsubscribe()
    }, [])

    useEffect(() => {
        if (!session) {
            setRole(null);
            setLoading(false);
            return;
        }
        supabase.from('profiles').select('role').eq('id', session.user.id).single()
        .then(({ data }) => {setRole(data?.role ?? null); setLoading(false)})
    }, [session])

    return (
        <AuthContext.Provider value={{ session, role, loading}}>
            {children}
        </AuthContext.Provider>
    )
}
