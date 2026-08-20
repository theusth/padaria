import { supabase } from './supabase';

const q = async (promise) => {
  const { data, error } = await promise;
  if (error) throw error;
  return data;
};
const optional = async (promise, fallback = []) => { try { return (await q(promise)) ?? fallback; } catch { return fallback; } };

export async function fetchProfile(userId) {
  if (!supabase || !userId) return null;
  return q(supabase.from('profiles').select('*').eq('id', userId).maybeSingle());
}

export async function fetchAdminData() {
  const [products, transactions, invoices] = await Promise.all([
    optional(supabase.from('products').select('*').order('created_at', { ascending:false })),
    optional(supabase.from('financial_transactions').select('*').order('created_at', { ascending:false })),
    optional(supabase.from('invoices').select('*').order('created_at', { ascending:false })),
  ]);
  const [employees, suppliers, settings] = await Promise.all([
    optional(supabase.from('employees').select('*').order('created_at', { ascending:false })),
    optional(supabase.from('suppliers').select('*').order('created_at', { ascending:false })),
    optional(supabase.from('app_settings').select('*').eq('id',1).maybeSingle(), null),
  ]);
  return {products, transactions, invoices, employees, suppliers, settings};
}

export async function fetchCreditData() {
  const [customers, entries] = await Promise.all([
    q(supabase.from('credit_customers').select('*').order('name')),
    q(supabase.from('credit_entries').select('*').order('created_at', { ascending:false })),
  ]);
  return {customers, entries};
}

export const createCreditCustomer = row => q(supabase.from('credit_customers').insert(row).select().single());
export const updateCreditCustomer = (id,row) => q(supabase.from('credit_customers').update(row).eq('id',id).select().single());
export const createCreditEntry = row => q(supabase.from('credit_entries').insert(row).select().single());
export const deleteCreditEntry = id => q(supabase.from('credit_entries').delete().eq('id',id));

export const createProduct = row => q(supabase.from('products').insert(row).select().single());
export const updateProduct = (id,row) => q(supabase.from('products').update(row).eq('id',id).select().single());
export const deleteProduct = id => q(supabase.from('products').delete().eq('id',id));
export const createTransaction = row => q(supabase.from('financial_transactions').insert(row).select().single());
export const deleteTransaction = id => q(supabase.from('financial_transactions').delete().eq('id',id));
export const createInvoice = row => q(supabase.from('invoices').insert(row).select().single());
export const deleteInvoice = id => q(supabase.from('invoices').delete().eq('id',id));
export const createSupplier = row => q(supabase.from('suppliers').insert(row).select().single());
export const deleteSupplier = id => q(supabase.from('suppliers').delete().eq('id',id));
export const saveSettings = row => q(supabase.from('app_settings').upsert({id:1,...row,updated_at:new Date().toISOString()}).select().single());

export async function setUserRole(userId, role, name='') {
  return q(supabase.from('profiles').upsert({id:userId,role,name,updated_at:new Date().toISOString()}).select().single());
}
