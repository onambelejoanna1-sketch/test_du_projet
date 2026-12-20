package backend;

import java.lang.System;
import java.sql.*;

import java.net.ServerSocket;
import java.net.Socket;
import java.net.InetAddress;
import java.net.InetSocketAddress;
import java.io.IOException;
import java.io.DataOutputStream;
import java.io.DataInputStream;


public class server{

    public static void main(){

        try{

            ServerSocket gestionnaire_connexion = new ServerSocket();
            gestionnaire_connexion.bind(new InetSocketAddress("127.0.0.1", 13000));
            System.out.printf( "Sereur en marche..." );
            Socket point_communication = gestionnaire_connexion.accept();

            DataInputStream in = new DataInputStream(point_communication.getInputStream());
            DataOutputStream out = new DataOutputStream(point_communication.getOutputStream());

            String code = in.readUTF();

            while(!code.equals("DECONNEXION")){

                if(code.equals("CONNEXION")){

                    String nom_utilisateur = in.readUTF();
                    String mot_de_passe = in.readUTF();

                    if(mot_de_passe.equals("Refuse")){

                        out.writeByte(0);

                    }
                    else{

                        out.writeByte(1);
                        out.writeUTF("Connexion acceptee");

                    }

                }

                if(code.equals("OBTENIR_LISTE_DOCUMENTS")){

                    byte type = in.readByte();
                    byte statut = in.readByte();

                    long client = in.readLong();

                    long date_debut = in.readLong();
                    long date_fin = in.readLong();

                    out.writeByte(1);
                    out.writeShort(3);
                    out.writeUTF("document1");
                    out.writeUTF("document2");
                    out.writeUTF("document3");

                }

                if(code.equals("SUPPRIMER_DOCUMENT")){

                    long id_document = in.readLong();

                    out.writeByte(1);
                    out.writeUTF("Suppression de : " + Long.toString(id_document) + " \n ");

                }

                if(code.equals("CREER_DOCUMENT")){

                    String numero_attribue_document = in.readUTF();
                    byte taux_remise = in.readByte();
                    long remise = in.readLong();
                    boolean exonere = in.readBoolean();
                    String motif = in.readUTF();

                    short nombre_sections = in.readShort();
                    for(int section = 0; section < nombre_sections; section++){

                        String nom_section = in.readUTF();

                        short nombre_lignes = in.readShort();
                        for(int ligne = 0; ligne < nombre_lignes; ligne++){

                            short numero_ligne = in.readShort();
                            String libelle_ligne = in.readUTF();
                            short quantite = in.readShort();
                            short nombre_jours = in.readShort();
                            short nombre_personnes = in.readShort();
                            long prix = in.readLong();

                        }

                    }

                    out.writeByte(1);

                }

                if(code.equals("OBTENIR_DOCUMENT")){

                    long id_document = in.readLong();

                    out.writeLong(id_document);
                    out.writeUTF("***");
                    out.writeByte(0);
                    out.writeLong(0);//Date de creation
                    out.writeLong(0);//Date d'emission
                    out.writeByte(0);
                    out.writeByte(-1);
                    out.writeLong(0);
                    out.writeBoolean(true);

                    //Sections
                    out.writeShort(1);
                    out.writeUTF("HI");
                    out.writeShort(1);
                    out.writeShort(0);
                    out.writeUTF("Line");
                    out.writeShort(1);
                    out.writeShort(0);
                    out.writeShort(0);
                    out.writeLong(200);

                }

                if(code.equals("MODIFIER_DOCUMENT")){

                    long id_document = in.readLong();
                    String numero_attribue_document = in.readUTF();
                    byte taux_remise = in.readByte();
                    long remise = in.readLong();
                    boolean exonere = in.readBoolean();
                    String motif = in.readUTF();

                    short nombre_nouvelles_sections = in.readShort();
                    for(short section = 0; section < nombre_nouvelles_sections; section++){

                        short numero_section = in.readShort();
                        String titre_section = in.readUTF();

                        short nombre_lignes = in.readShort();
                        for(short ligne = 0; ligne < nombre_lignes; ligne++){

                            short numero_ligne = in.readShort();
                            String libelle_ligne = in.readUTF();
                            System.out.printf("\tNouvelle ligne : %s\n", libelle_ligne);
                            short quantite = in.readShort();
                            short nombre_jours = in.readShort();
                            short nombre_personnes = in.readShort();
                            long prix = in.readLong();

                        }

                    }

                    short nombre_sections_modifiees = in.readShort();
                    for(short section = 0; section < nombre_sections_modifiees; section++){

                        short numero_attribue_section_modifiee = in.readShort();
                        String titre_section = in.readUTF();

                        short nombre_lignes_inserees = in.readShort();
                        for(int ligne_inseree = 0; ligne_inseree < nombre_lignes_inserees; ligne_inseree++){

                            short index_ligne = in.readShort();
                            String libelle_ligne = in.readUTF();

                            short quantite = in.readShort();
                            short nombre_jours = in.readShort();
                            short nombre_personnes = in.readShort();
                            long prix = in.readLong();

                        }

                        short nombre_lignes_modifiees = in.readShort();
                        for(int ligne_modifiee = 0; ligne_modifiee < nombre_lignes_modifiees; ligne_modifiee++){

                            short index_ligne = in.readShort();
                            String libelle_ligne = in.readUTF();

                            short quantite = in.readShort();
                            short nombre_jours = in.readShort();
                            short nombre_personnes = in.readShort();

                            long prix = in.readLong();

                        }

                        short nombre_lignes_supprimees = in.readShort();
                        for(int ligne_supprimee = 0; ligne_supprimee < nombre_lignes_supprimees; ligne_supprimee++){

                            short index_ligne_a_supprimer = in.readShort();
                            System.out.printf("\tLigne a supprimer : %d\n", index_ligne_a_supprimer);

                        }

                    }

                    short nombre_sections_supprimees = in.readShort();
                    for(int section_supprimee = 0; section_supprimee < nombre_sections_supprimees; section_supprimee++){

                        short index_section_a_supprimer = 0;
                        System.out.printf("Retrait de la section : %d\n", index_section_a_supprimer);

                    }

                    out.writeByte(1);

                }


                if(code.equals("CREER_ARTICLE")){

                    String nom_article = in.readUTF();
                    Byte genre_article = in.readByte();
                    long prix = in.readLong();
                    long unite_article = in.readLong();
                    long famille = in.readLong();

                    out.writeByte(1);
                    out.writeUTF("Nouvel article.\n");

                }

                if(code.equals("SUPPRIMER_ARTICLE")){

                    long id_article = in.readLong();

                    out.writeByte(1);

                }

                if(code.equals("MODIFIER_ARTICLE")){

                    long id_article = in.readLong();

                    String nom_article = in.readUTF();
                    byte genre_article = in.readByte();
                    long prix = in.readLong();
                    long unite_article = in.readLong();
                    long famille = in.readLong();

                    out.writeByte(1);

                }

                if(code.equals("OBTENIR_ARTICLE")){

                    long id_article = in.readLong();


                    out.writeByte(1);

                    out.writeLong(id_article);
                    out.writeUTF("Ab");
                    out.writeByte(0);
                    out.writeLong(7000);
                    out.writeLong(0);
                    out.writeLong(0);

                }

                if(code.equals("OBTENIR_LISTE_ARTICLES")){

                    long famille = in.readLong();

                    out.writeByte(1);

                    out.writeLong(3);
                    out.writeUTF("a");
                    out.writeUTF("c");
                    out.writeUTF("b");

                }

                if(code.equals("OBTENIR_LISTE_CLIENTS")){

                    byte type_recherche = in.readByte();
                    if(type_recherche == 0){

                        in.readUTF();

                    }
                    else if(type_recherche == 1){

                        in.readByte();

                    }
                    else if(type_recherche == 2){

                        in.readLong();

                    }

                    out.writeByte(1);

                    out.writeLong(3);
                    out.writeUTF("x");
                    out.writeUTF("y");
                    out.writeUTF("z");

                }
                if(code.equals("OBTENIR_CLIENT")){

                    long id_client = in.readLong();

                    out.writeByte(1);

                    out.writeLong(id_client);
                    out.writeByte(0);
                    out.writeUTF("w");
                    out.writeUTF("niu");
                    out.writeUTF("77");
                    out.writeUTF("...");
                    out.writeBoolean(false);

                    out.writeLong(2);
                    out.writeLong(0);
                    out.writeUTF("...");
                    out.writeLong(1);
                    out.writeUTF("...");

                }
                if(code.equals("MODIFIER_CLIENT")){

                    long id_client = in.readLong();

                    byte genre_client = in.readByte();
                    String nom_client = in.readUTF();
                    String niu_client = in.readUTF();
                    String numero_telephone = in.readUTF();
                    String courriel = in.readUTF();
                    boolean archive = in.readBoolean();


                    long nombre_adresses_inserees = in.readLong();
                    for(long adresse_inseree = 0; adresse_inseree < nombre_adresses_inserees; adresse_inseree++){

                        System.out.printf("Adresse %s\n", in.readUTF());

                    }

                    long nombre_adresses_modifiees = in.readLong();
                    for(long adresse_modifiee = 0; adresse_modifiee < nombre_adresses_modifiees; adresse_modifiee++){

                        System.out.printf("Adresse modifiee : %d %s\n", in.readLong(), in.readUTF());

                    }

                    long nombre_adresses_supprimees = in.readLong();
                    for(long adresse_supprimee = 0; adresse_supprimee < nombre_adresses_supprimees; adresse_supprimee++){

                        System.out.printf("Adresse supprimee : %d\n", in.readLong());

                    }

                    out.writeByte(1);

                }
                if(code.equals("CREER_CLIENT")){

                    byte genre_client = in.readByte();
                    String nom_client = in.readUTF();
                    String niu_client = in.readUTF();
                    String numero_telephone = in.readUTF();
                    String courriel = in.readUTF();
                    boolean archive = in.readBoolean();


                    long nombre_adresses = in.readLong();
                    for(long adresse = 0; adresse < nombre_adresses; adresse++){

                        System.out.printf("Nouvelle adresse : %s\n", in.readUTF());

                    }

                    out.writeByte(1);

                }
                if(code.equals("SUPPRIMER_CLIENT")){

                    long id_client = in.readLong();

                    out.writeByte(1);

                }


                code = in.readUTF();

            }


        }catch(IOException e){

            System.out.printf("Une erreur est survenue lors de la communication : %s\n", e.getMessage());

        }

    }

}
