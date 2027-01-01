import { useEffect,useState } from 'react';
import { Alert,Button,ScrollView,StyleSheet,Text,TextInput,View } from 'react-native';
import { useLocalSearchParams } from 'expo-router';
import { supabase } from '@/lib/supabase';
import { maskContactDetails } from '@/lib/contact-masking';

type Trip={id:string;host_id:string;title:string;destination:string;description:string|null;start_date:string;end_date:string;budget_per_person:number;available_seats:number;vibe_tags:string[]|null};
export default function TripDetailsScreen(){
 const {id}=useLocalSearchParams<{id:string}>();const [trip,setTrip]=useState<Trip|null>(null);const [intro,setIntro]=useState('');const [busy,setBusy]=useState(false);
 useEffect(()=>{if(!id)return;supabase.from('trips').select('*').eq('id',id).single().then(({data,error})=>{if(error)Alert.alert('Unable to load trip',error.message);else setTrip(data as Trip);});},[id]);
 async function requestJoin(){if(!trip||busy)return;setBusy(true);const {data}=await supabase.auth.getUser();if(!data.user){setBusy(false);return Alert.alert('Sign in required');}if(data.user.id===trip.host_id){setBusy(false);return Alert.alert('This is your trip');}
 const {error}=await supabase.from('trip_members').insert({trip_id:trip.id,user_id:data.user.id,intro_message:maskContactDetails(intro),status:'pending'});
 setBusy(false);if(error)Alert.alert('Request not sent',error.message);else Alert.alert('Request sent','The host can now review your request.');
 }
 if(!trip)return <View style={styles.container}><Text>Loading trip…</Text></View>;
 return <ScrollView contentContainerStyle={styles.container}><Text style={styles.title}>{trip.title}</Text><Text style={styles.destination}>{trip.destination}</Text><Text>{trip.start_date} – {trip.end_date}</Text><Text>₹{trip.budget_per_person} per person</Text><Text>{trip.available_seats} seats available</Text><Text>{(trip.vibe_tags??[]).join(' · ')}</Text>{trip.description?<Text>{trip.description}</Text>:null}<View style={styles.rule}/><Text style={styles.label}>Introduce yourself to the host</Text><TextInput multiline value={intro} onChangeText={setIntro} placeholder="Tell the host why you'd like to join" style={styles.input}/><Text style={styles.hint}>Contact details and external links are masked before your request is sent.</Text><Button title={busy?'Sending…':'Request to join'} disabled={busy||trip.available_seats<1} onPress={requestJoin}/></ScrollView>;
}
const styles=StyleSheet.create({container:{padding:22,gap:12},title:{fontSize:28,fontWeight:'800'},destination:{fontSize:18,color:'#555'},rule:{height:1,backgroundColor:'#ddd',marginVertical:8},label:{fontWeight:'700'},input:{minHeight:100,borderWidth:1,borderColor:'#ccc',borderRadius:10,padding:12,textAlignVertical:'top'},hint:{fontSize:12,color:'#666'}});
