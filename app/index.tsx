import { useEffect, useState } from 'react';
import { ActivityIndicator, Button, StyleSheet, Text, View } from 'react-native';
import { Link, router } from 'expo-router';
import { Session } from '@supabase/supabase-js';
import { supabase } from '@/lib/supabase';
export default function HomeScreen() {
 const [session,setSession]=useState<Session|null>(null); const [loading,setLoading]=useState(true);
 useEffect(()=>{supabase.auth.getSession().then(({data})=>{setSession(data.session);setLoading(false);});const {data:listener}=supabase.auth.onAuthStateChange((_e,next)=>setSession(next));return()=>listener.subscription.unsubscribe();},[]);
 if(loading)return <ActivityIndicator style={styles.center}/>;
 return <View style={styles.container}><Text style={styles.brand}>Strangertrip</Text><Text style={styles.subtitle}>Find your people. Explore together.</Text>
 {session?<><Button title="Explore trips" onPress={()=>router.push('/trips')}/><Button title="Create a trip" onPress={()=>router.push('/create-trip')}/><Button title="Sign out" onPress={()=>supabase.auth.signOut()}/></>:<Link href="/auth" style={styles.link}>Sign in or create an account</Link>}</View>;
}
const styles=StyleSheet.create({center:{flex:1},container:{flex:1,justifyContent:'center',padding:28,gap:18},brand:{fontSize:36,fontWeight:'800',textAlign:'center'},subtitle:{fontSize:16,textAlign:'center',color:'#666',marginBottom:16},link:{textAlign:'center',color:'#2563eb',fontWeight:'700'}});
