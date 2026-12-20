package structure;
//Il s'agit ici de la representation d'un document dans l'ecran d'edition et de consultation d'un devis/d'une facture specifique

import javax.swing.JButton;
import javax.swing.JComponent;
import javax.swing.JFormattedTextField;
import javax.swing.JLabel;

import composant.TotalLabel;

import java.awt.Component;
import java.awt.Container;
import java.awt.Dimension;
import java.beans.PropertyChangeEvent;
import java.beans.PropertyChangeListener;
import java.util.ArrayList;
import java.awt.LayoutManager;;

public class Document extends JComponent{

    int identifiant;

    JLabel numero;
    JLabel creation_date;
    JLabel emission_date;

    JFormattedTextField taux_de_remise;

    ArrayList< Section > sections;

    JLabel status;

    JButton nouvelle_section;

    JButton emettre;
    JButton sauvegarder;

    TotalLabel total;

    public Document(){

        total = new TotalLabel();
        sections = new ArrayList< Section >();

        add( total.total_en_chiffres );
        add( total.total_en_lettres );

        setLayout( new AgenceurDocument() );

    }

    public void ajouter_une_section( boolean section_main_doeuvre ){

        Section nouvelle_section = new Section( section_main_doeuvre );
        nouvelle_section.ajouter_une_ligne();
        nouvelle_section.ajouter_une_ligne();
        nouvelle_section.ajouter_une_ligne();

        sections.add( nouvelle_section );
        add( nouvelle_section );

        nouvelle_section.sous_total.addPropertyChangeListener( new PropertyChangeListener() {

            @Override public void propertyChange( PropertyChangeEvent event ){

                if( event.getPropertyName().equals( "sous_total" ) ){

                    int nouveau_total = 0;
                    for( Section section: sections ){

                        nouveau_total += ( Integer )section.sous_total.getClientProperty( "sous_total" );

                    }
                    total.setValue( nouveau_total );

                }

            }

        });



    }

}

class AgenceurDocument implements LayoutManager{


    @Override public void addLayoutComponent( String associated_string, Component component ){}
    @Override public void removeLayoutComponent( Component component ){}

    @Override public Dimension preferredLayoutSize( Container parent ){ return minimumLayoutSize( parent ); }

    @Override public Dimension minimumLayoutSize( Container parent ){

        int hauter_minimale = 0;
        Document document = ( Document )parent;

        for( Section section: document.sections ){

            hauter_minimale += section.getMinimumSize().getHeight();
            hauter_minimale += 10;

        }

        return new Dimension( 300, hauter_minimale );

    }

    @Override public void layoutContainer( Container parent ){

        Document document = ( Document )parent;

        int y = 0;

        for( Section section: document.sections ){

            section.setBounds( 0, y, (int)( document.getSize().getWidth() * 0.65 ), (int)section.getMinimumSize().getHeight() );
            y += 10 + (int)section.getMinimumSize().getHeight();

        }

        y = 0;

        document.total.total_en_chiffres.setBounds( (int)( document.getSize().getWidth() - document.getSize().getWidth() * 0.3 ), y, (int)( document.getSize().getWidth() * 0.2 ), (int)document.total.total_en_chiffres.getMinimumSize().getHeight() );
        y += (int)document.total.total_en_chiffres.getMinimumSize().getHeight();
        document.total.total_en_lettres.setBounds( (int)( document.getSize().getWidth() - document.getSize().getWidth() * 0.3 ), y, (int)( document.getSize().getWidth() * 0.2 ), (int)document.total.total_en_lettres.getMinimumSize().getHeight() );

    }



}
